namespace PipEars;

/// Turns the cartridge's packets back into sound. The packet is described in ../pip_cartridge/sound.h.
public sealed class SoundDecoder
{
    static readonly int[] Steps = [
        7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107,
        118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963,
        1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894,
        6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794,
        32767];
    static readonly int[] Turns = [-1, -1, -1, -1, 2, 4, 6, 8];
    const int Header = 6;

    int _next = -1;
    public int Lost { get; private set; }

    public short[] Decode(ReadOnlySpan<byte> p)
    {
        if (p.Length <= Header) return [];
        int number = p[0] | p[1] << 8, last = (short)(p[2] | p[3] << 8), index = Math.Min((int)p[4], 88);
        int count = (p.Length - Header) * 2;
        // A gap is filled with quiet, so the words either side stay the right distance apart.
        int missed = _next < 0 ? 0 : number - _next & 0xFFFF;
        if (missed > 100) missed = 0;
        Lost += missed;
        _next = number + 1 & 0xFFFF;
        var o = new short[(missed + 1) * count];
        int at = missed * count;
        for (int i = Header; i < p.Length; i++)
            for (int half = 0; half < 2; half++)
            {
                int c = half == 0 ? p[i] & 15 : p[i] >> 4, step = Steps[index], d = step >> 3;
                if ((c & 4) != 0) d += step;
                if ((c & 2) != 0) d += step >> 1;
                if ((c & 1) != 0) d += step >> 2;
                last = Math.Clamp((c & 8) != 0 ? last - d : last + d, short.MinValue, short.MaxValue);
                index = Math.Clamp(index + Turns[c & 7], 0, 88);
                o[at++] = (short)last;
            }
        return o;
    }
}

/// Notices when somebody starts talking and when they have finished.
public sealed class Turn
{
    const int Frame = 480;             // 30 ms
    const double Quietest = 60;        // softer than this is never talking, however quiet the room
    const double Above = 3.0;          // this many times louder than the room is
    const int StartFrames = 3;         // for this long
    const int EndFrames = 27;          // and it is over after 0.8 s of quiet
    const int Patience = 267;          // nobody has said anything for 8 s
    const int Longest = 267;           // nobody needs 8 s for one word

    readonly List<float> _all = [];
    readonly List<short> _part = [];
    double _room = -1;
    int _frames, _loud, _quiet, _began = -1;

    public enum State { Waiting, Talking, Said, Nothing }
    public State Now { get; private set; } = State.Waiting;
    /// 0 to 1, for the picture on screen.
    public double Level { get; private set; }

    public void Add(ReadOnlySpan<short> sound)
    {
        foreach (short s in sound)
        {
            if (Now is State.Said or State.Nothing) return;
            _part.Add(s);
            _all.Add(s / 32768f);
            if (_part.Count == Frame) Step();
        }
    }

    void Step()
    {
        double sum = 0;
        foreach (short s in _part) sum += (double)s * s;
        double rms = Math.Sqrt(sum / Frame);
        _part.Clear();
        _frames++;
        // The room is the quietest it has been lately: drops at once, creeps up slowly.
        _room = _room < 0 ? rms : rms < _room ? rms : _room * 1.004 + 0.02;
        double need = Math.Max(Quietest, _room * Above);
        Level = Math.Clamp(Math.Log10(Math.Max(rms, 1) / need) / 1.2 + 0.25, 0, 1);
        bool loud = rms > need;
        if (Now == State.Waiting)
        {
            _loud = loud ? _loud + 1 : 0;
            if (_loud >= StartFrames)
            {
                Now = State.Talking;
                _began = _frames;
            }
            else if (_frames > Patience) Now = State.Nothing;
        }
        else
        {
            _quiet = loud ? 0 : _quiet + 1;
            if (_quiet >= EndFrames || _frames - _began > Longest) Now = State.Said;
        }
    }

    /// What was said, with a little air before it, brought up to a good level: the cartridge's microphone is quiet.
    public float[] Speech()
    {
        int from = Math.Max(0, (_began - StartFrames - 10) * Frame);
        var cut = _all.GetRange(from, _all.Count - from).ToArray();
        float peak = 0.001f;
        foreach (float s in cut) peak = Math.Max(peak, Math.Abs(s));
        float up = Math.Min(0.7f / peak, 40f);
        // Whisper wants at least a second to work with.
        var o = new float[Math.Max(cut.Length + 8000, 24000)];
        for (int i = 0; i < cut.Length; i++) o[i + 4000] = cut[i] * up;
        return o;
    }
}
