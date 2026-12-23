using Anthropic;
using Anthropic.Helpers;
using Anthropic.Models.Beta.Messages;

namespace PipEars;

/// Asks Claude for the rap and hands it over a line at a time as it is written.
public static class Rap
{
    const string Model = "claude-opus-5-6";
    static readonly TimeSpan Longest = TimeSpan.FromSeconds(60);

    /// The key lives in a file beside the game on her laptop, never in the game or the repository.
    public static string? Key(string path)
    {
        if (!File.Exists(path)) return null;
        string key = File.ReadAllText(path).Trim();
        return key.Length > 0 ? key : null;
    }

    public static async Task Write(string key, string brief, string[] words, Action<string> line)
    {
        using var clock = new CancellationTokenSource(Longest);
        var client = new AnthropicClient { ApiKey = key, MaxRetries = 1 };
        var ask = new MessageCreateParams
        {
            Model = Model,
            MaxTokens = 6000,
            System = brief,
            OutputConfig = new BetaOutputConfig { Effort = Effort.Low },
            // If the safety checks turn a word down, a model that will take it answers instead.
            Fallbacks = new Default(),
            Betas = ["server-side-fallback-2026-07-01"],
            Messages = [new BetaUserMessageParam { Content = "The words: " + string.Join(", ", words) }],
        };
        var whole = new BetaMessageContentAggregator();
        string part = "";
        await foreach (var e in client.Beta.Messages.CreateStreaming(ask, clock.Token).CollectAsync(whole).WithCancellation(clock.Token))
        {
            if (!e.TryPickContentBlockDelta(out var delta) || !delta.Delta.TryPickText(out var text)) continue;
            part += text.Text;
            int end;
            while ((end = part.IndexOf('\n')) >= 0)
            {
                line(part[..end].Trim());
                part = part[(end + 1)..];
            }
        }
        if (part.Trim().Length > 0) line(part.Trim());
        var why = whole.Message().StopReason;
        if (why?.Raw() != "end_turn") throw new Exception("stopped early: " + why?.Raw());
    }
}
