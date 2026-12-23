using System.Text;
using System.Text.RegularExpressions;
using Whisper.net;

namespace PipEars;

/// Speech to words, on this computer, with no internet (Whisper).
public sealed class Words : IDisposable
{
    // Nudges it towards short everyday things rather than whole sentences.
    const string Hint = "One word or a short phrase: spoon, dragon, butter, Tuesday, hot air balloon.";
    readonly WhisperFactory _factory;

    public Words(string model) => _factory = WhisperFactory.FromPath(model);

    public async Task<string> Hear(float[] speech)
    {
        await using var ear = _factory.CreateBuilder().WithLanguage("en").WithPrompt(Hint).WithNoContext()
            .WithSingleSegment().WithAudioContextSize(Math.Clamp(speech.Length / 320 + 128, 384, 1500)).WithThreads(Math.Clamp(Environment.ProcessorCount / 2, 2, 6)).Build();
        var said = new StringBuilder();
        await foreach (var part in ear.ProcessAsync(speech)) said.Append(part.Text).Append(' ');
        return Tidy(said.ToString());
    }

    /// The word itself, out of "Um, the word is... spoon!". Empty if there was only noise.
    public static string Tidy(string said)
    {
        said = Regex.Replace(said, @"\[[^\]]*\]|\([^)]*\)|\*[^*]*\*|♪", " ");
        said = Regex.Replace(said, @"[^\p{L}\p{N}' -]", " ");
        said = Regex.Replace(said, @"\s+", " ").Trim(' ', '-', '\'').ToLowerInvariant();
        string was;
        do
        {
            was = said;
            said = Regex.Replace(said, @"^(um+|uh+|er+m*|hm+|oh|ok|okay|so|well|right|how about|what about|let's go with|let's say|let's do|i'll say|i'll go with|the word is|my word is|the next word is|it's|maybe|i say)\s+", "");
            said = Regex.Replace(said, @"^(a|an|the|some)\s+(?=\S)", "");
            said = Regex.Replace(said, @"\s+(please|pip)$", "");
        } while (said != was);
        // "Spoon, spoon." is one word said twice.
        var words = said.Split(' ', StringSplitOptions.RemoveEmptyEntries);
        if (words.Length % 2 == 0 && words.Length > 0
            && words[..(words.Length / 2)].SequenceEqual(words[(words.Length / 2)..])) words = words[..(words.Length / 2)];
        if (words.Length > 5) words = words[..5];
        return string.Join(' ', words);
    }

    public void Dispose() => _factory.Dispose();
}
