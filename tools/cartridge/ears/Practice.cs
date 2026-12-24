namespace PipEars;

/// Stands in for Claude until there is a real key: claude_key.txt holding only the word "pretend". It takes about as
/// long, hands the rap over a line at a time the same way, and uses her words, so everything up to the writing is really
/// tried. Nothing leaves the laptop and nothing is spent. The first line says it is a practice.
public static class Practice
{
    public const string Key = "pretend";
    static readonly TimeSpan Thinking = TimeSpan.FromSeconds(4), BetweenLines = TimeSpan.FromMilliseconds(250);

    // A * in front of each of the four words the beats fall on; {0}, {1}, {2} are her words. See rap_brief.txt.
    static readonly string[] Opening = [
        "This *one is a *practice, it's *only a *test,",
        "So *don't ask for *much and I'll *give you my *best.",
        "The *clever one's *out and he *hasn't a *key,",
        "So *all of the *writing is *left up to *me.",
    ];
    static readonly string[][] Verses = [
        [
            "I *asked for a *word and you *gave me a *{0},",
            "I *thought about *that and I *sat on a *log.",
            "I *showed a new *{0} to a *frog that I *know,",
            "He *looked at it *hard and he *said, \"Is that *so?\"",
            "I *gave him a *bun and he *gave me a *shoe,",
            "I *said, \"Is that *fair?\" and he *said that it'd *do.",
            "So *now I've a *shoe and I've *nowhere to *sit,",
            "And the *frog has the *{0} and he's *thrilled with *it.",
        ],
        [
            "The *next thing you *gave me was *{1}. Oh *dear.",
            "I've *not had a *{1} in the *best of a *year.",
            "I *put it in *water to *see if it'd *float,",
            "It *went round the *marsh and it *borrowed a *boat.",
            "I *shouted, \"Come *back!\" and it *shouted, \"What *for?\"",
            "I *said, \"There's *ice cream.\" And it *rowed to the *shore.",
            "We *had one *each and we *sat in the *sun,",
            "And the *{1} had *two, and I *only had *one.",
        ],
        [
            "You *finished with *{2}, and I *think that was *wise,",
            "I've *seen a few *things but a *{2}'s a *prize.",
            "I *wrapped it up *warm and I *gave it a *hat,",
            "I *asked, \"Are you *happy?\" It *didn't say *that.",
            "It *didn't say *much and it *didn't say *no,",
            "It *followed me *home and it *wouldn't let *go.",
            "I've *made it a *bed by the *side of my *own,",
            "Now the *{2} says it's *mine that's the *comfier *one.",
        ],
    ];
    static readonly string[] Hook = [
        "It's a *practice, a *practice, we're *having a *go,",
        "The *quick bits are *quick and the *slow bits are *slow.",
        "If *you can read *this then the *wiring's all *right,",
        "So *put in the *key and we'll *do it to*night.",
    ];
    static readonly string[] Ending = [
        "So *that was a *{0}, and a *{1}, and *tea,",
        "A *{2} in a *hat that's been *sleeping with *me.",
        "I've *got to the *end and I've *held it in *well,",
        "But I'd *stand a bit *back if you're *fond of your *smell.",
    ];

    public static IEnumerable<string> Lines(string[] words)
    {
        string[] w = [.. Enumerable.Range(0, 3).Select(i => i < words.Length ? words[i].ToUpperInvariant() : "SPOON")];
        IEnumerable<string> All() => [.. Opening, .. Verses[0], .. Hook, .. Verses[1], .. Hook, .. Verses[2], .. Ending];
        return All().Select(line => string.Format(line, w[0], w[1], w[2]));
    }

    public static async Task Write(string[] words, Action<string> line)
    {
        await Task.Delay(Thinking);
        foreach (string one in Lines(words))
        {
            line(one);
            await Task.Delay(BetweenLines);
        }
    }
}
