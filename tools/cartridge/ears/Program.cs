// The game's ears (THE-305). Godot can only see the cartridge as a gamepad, so this small program runs beside the game:
// it takes the sound from the cartridge over Bluetooth, turns it into words, and asks Claude for the rap.
// The game starts it, and it stops when the game does. How to build it and what it says: docs/recipes/rap.md.
//
// It calls the game back on the port it is given, and they talk in lines of JSON:
//   game: {"do":"listen"}  {"do":"stop"}  {"do":"rap","words":["spoon","dragon"]}
//   ears: ready (live: is there a key), board (here), level (v), thinking, heard (text), nothing, line (text), done,
//         failed (why)
using System.Net.Sockets;
using System.Text.Json;
using PipEars;

string? Arg(string name) => Array.IndexOf(args, name) is var i && i >= 0 && i + 1 < args.Length ? args[i + 1] : null;

string beside = AppContext.BaseDirectory;
var words = new Lazy<Words>(() => new Words(Arg("--model") ?? Path.Combine(beside, "words.bin")));
string brief = File.ReadAllText(Arg("--brief") ?? Path.Combine(beside, "rap_brief.txt"));
string? key = Rap.Key(Arg("--key") ?? Path.Combine(beside, "claude_key.txt"));
bool practice = string.Equals(key, Practice.Key, StringComparison.OrdinalIgnoreCase);

if (Arg("--say") is { } folder)  // by hand: what does it hear in these recordings?
{
    foreach (string file in Directory.GetFiles(folder, "*.packets").Order(StringComparer.Ordinal))
    {
        byte[] all = File.ReadAllBytes(file);
        var d = new SoundDecoder();
        var t = new Turn();
        for (int at = 0; at < all.Length; at += all[at] + 1) t.Add(d.Decode(all.AsSpan(at + 1, all[at])));
        var clock = System.Diagnostics.Stopwatch.StartNew();
        string got = t.Now == Turn.State.Said ? await words.Value.Hear(t.Speech()) : "(" + t.Now + ")";
        Console.WriteLine($"{Path.GetFileNameWithoutExtension(file)}\t{got}\t{clock.ElapsedMilliseconds} ms");
    }
    return;
}

using var game = new TcpClient();
await game.ConnectAsync("127.0.0.1", int.Parse(Arg("--port") ?? throw new Exception("--port is needed")));
game.NoDelay = true;
var stream = game.GetStream();
var gate = new object();

void Tell(object what)
{
    try
    {
        lock (gate) stream.Write([.. JsonSerializer.SerializeToUtf8Bytes(what), (byte)'\n']);
    }
    catch (IOException) { Environment.Exit(0); }  // the game has gone
}

void Log(string what)
{
    Console.WriteLine(what);
    Tell(new { say = "log", text = what });
}

IBoard board = Arg("--pretend") is { } recordings ? new PretendBoard(recordings) :
#if WINDOWS
    new BluetoothBoard(Log);
#else
    throw new Exception("this build has no Bluetooth: give it --pretend <folder>");
#endif

var turnLock = new object();
Turn? turn = null;
SoundDecoder decoder = new();
DateTime listenedAt = default, levelAt = default, heardAt = default;

board.Here += here => Tell(new { say = "board", here });
board.Packet += packet =>
{
    lock (turnLock)
    {
        heardAt = DateTime.UtcNow;
        short[] sound = decoder.Decode(packet);
        if (turn == null) return;
        turn.Add(sound);
        if ((DateTime.UtcNow - levelAt).TotalMilliseconds > 50)
        {
            levelAt = DateTime.UtcNow;
            Tell(new { say = "level", v = Math.Round(turn.Level, 2) });
        }
        if (turn.Now is Turn.State.Said or Turn.State.Nothing)
        {
            var over = turn;
            turn = null;
            _ = Task.Run(() => Finish(over));
        }
    }
};

async Task Finish(Turn over)
{
    try
    {
        try { await board.Listen(false); } catch (Exception e) { Log("could not stop the cartridge: " + e.Message); }
        string text = "";
        if (over.Now == Turn.State.Said)
        {
            Tell(new { say = "thinking" });
            text = await words.Value.Hear(over.Speech());
        }
        if (decoder.Lost > 0) Log($"{decoder.Lost} packets of sound went missing");
        if (text == "") Tell(new { say = "nothing" });
        else Tell(new { say = "heard", text });
    }
    catch (Exception e)
    {
        Log("could not make out the words: " + e.Message);
        Tell(new { say = "nothing" });
    }
}

async Task Listen()
{
    lock (turnLock)
    {
        turn = new Turn();
        decoder = new SoundDecoder();
        listenedAt = heardAt = DateTime.UtcNow;
    }
    try { await board.Listen(true); }
    catch (Exception e)
    {
        lock (turnLock) turn = null;
        Log("could not ask the cartridge to listen: " + e.Message);
        Tell(new { say = "nothing" });
    }
}

// Asked to listen, and the sound never came or dried up: say so rather than leave the game waiting.
_ = Task.Run(async () =>
{
    while (true)
    {
        await Task.Delay(250);
        Turn? over = null;
        lock (turnLock)
            if (turn != null && (DateTime.UtcNow - heardAt).TotalSeconds > 3)
            {
                over = turn;
                turn = null;
            }
        if (over == null) continue;
        Log("the sound stopped coming");
        await Finish(over);
    }
});

async Task WriteRap(string[] given)
{
    try
    {
        if (key == null) throw new Exception("there is no key file");
        Action<string> pass = text => Tell(new { say = "line", text });
        if (practice)
        {
            Log("practice key: writing the rap here, not asking Claude");
            await Practice.Write(given, pass);
        }
        else await Rap.Write(key, brief, given, pass);
        Tell(new { say = "done" });
    }
    catch (Exception e)
    {
        Tell(new { say = "failed", why = e.Message });
    }
}

Tell(new { say = "ready", live = key != null });
_ = Task.Run(() =>  // so the first word isn't slow
{
    try { _ = words.Value; } catch (Exception e) { Log("no speech model: " + e.Message); }
});

using var reader = new StreamReader(stream);
try
{
    while (await reader.ReadLineAsync() is { } order)
    {
        using var json = JsonDocument.Parse(order);
        switch (json.RootElement.GetProperty("do").GetString())
        {
            case "listen": _ = Listen(); break;
            case "stop":
                lock (turnLock) turn = null;
                try { await board.Listen(false); } catch (Exception) { }  // it stops by itself after 20 seconds
                break;
            case "rap":
                string[] given = [.. json.RootElement.GetProperty("words").EnumerateArray().Select(w => w.GetString() ?? "")];
                _ = WriteRap(given);
                break;
        }
    }
}
catch (IOException) { }
Environment.Exit(0);
