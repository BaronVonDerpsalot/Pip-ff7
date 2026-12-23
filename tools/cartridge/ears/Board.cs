namespace PipEars;

/// Something that can be asked to listen and sends back packets of sound.
public interface IBoard
{
    event Action<byte[]>? Packet;
    event Action<bool>? Here;
    Task Listen(bool on);
}

/// Stands in for the cartridge when testing: each time it is asked to listen it plays the next recording in a folder
/// (made by ../test/test_sound), at the speed it was spoken.
public sealed class PretendBoard : IBoard
{
    public event Action<byte[]>? Packet;
    public event Action<bool>? Here;
    readonly string[] _files;
    int _next;
    volatile int _turn;

    public PretendBoard(string folder)
    {
        _files = Directory.GetFiles(folder, "*.packets").Order(StringComparer.Ordinal).ToArray();
        _ = Task.Run(async () => { await Task.Delay(300); Here?.Invoke(true); });
    }

    public Task Listen(bool on)
    {
        int turn = ++_turn;
        if (on && _files.Length > 0)
        {
            byte[] all = File.ReadAllBytes(_files[_next++ % _files.Length]);
            _ = Task.Run(async () =>
            {
                var clock = System.Diagnostics.Stopwatch.StartNew();
                double due = 0;
                for (int at = 0; at < all.Length && turn == _turn; at += all[at] + 1)
                {
                    due += (all[at] - 6) * 2 / 16.0;
                    if (due > clock.ElapsedMilliseconds) await Task.Delay((int)(due - clock.ElapsedMilliseconds));
                    Packet?.Invoke(all[(at + 1)..(at + 1 + all[at])]);
                }
            });
        }
        return Task.CompletedTask;
    }
}

#if WINDOWS
/// The real one, over Bluetooth. It must already be paired with Windows (docs/recipes/cartridge.md); being a gamepad at
/// the same time doesn't get in the way.
public sealed class BluetoothBoard : IBoard
{
    public event Action<byte[]>? Packet;
    public event Action<bool>? Here;
    const string Name = "Pip Cartridge";
    static readonly Guid SoundService = new("7a1c0001-5069-7053-6f75-6e6401000000");
    static readonly Guid SoundOut = new("7a1c0002-5069-7053-6f75-6e6401000000");
    static readonly Guid TextService = new("6e400001-b5a3-f393-e0a9-e50e24dcca9e");
    static readonly Guid TextIn = new("6e400002-b5a3-f393-e0a9-e50e24dcca9e");

    Windows.Devices.Bluetooth.BluetoothLEDevice? _device;
    Windows.Devices.Bluetooth.GenericAttributeProfile.GattSession? _session;
    Windows.Devices.Bluetooth.GenericAttributeProfile.GattDeviceService? _soundService, _textService;
    Windows.Devices.Bluetooth.GenericAttributeProfile.GattCharacteristic? _sound, _text;
    readonly Action<string> _log;
    volatile bool _up;
    string _said = "";

    public BluetoothBoard(Action<string> log)
    {
        _log = log;
        _ = Task.Run(Keep);
    }

    /// Finds it, and finds it again whenever it goes.
    async Task Keep()
    {
        while (true)
        {
            if (!_up || _device?.ConnectionStatus != Windows.Devices.Bluetooth.BluetoothConnectionStatus.Connected)
            {
                if (_up)
                {
                    _up = false;
                    Here?.Invoke(false);
                }
                string trouble;
                try { trouble = await Connect(); }
                catch (Exception e) { trouble = e.Message; }
                if (trouble != _said) _log("cartridge: " + (_said = trouble));
                if (trouble == "connected")
                {
                    _up = true;
                    Here?.Invoke(true);
                }
            }
            await Task.Delay(2000);
        }
    }

    async Task<string> Connect()
    {
        Drop();
        var paired = await Windows.Devices.Enumeration.DeviceInformation.FindAllAsync(
            Windows.Devices.Bluetooth.BluetoothLEDevice.GetDeviceSelectorFromPairingState(true));
        var found = paired.FirstOrDefault(d => d.Name == Name);
        if (found == null) return "not paired with this computer";
        _device = await Windows.Devices.Bluetooth.BluetoothLEDevice.FromIdAsync(found.Id);
        if (_device == null) return "Windows would not open it";
        _session = await Windows.Devices.Bluetooth.GenericAttributeProfile.GattSession.FromDeviceIdAsync(_device.BluetoothDeviceId);
        _session.MaintainConnection = true;
        // Uncached: after new firmware Windows would otherwise go by what the old one had.
        var fresh = Windows.Devices.Bluetooth.BluetoothCacheMode.Uncached;
        var sounds = await _device.GetGattServicesForUuidAsync(SoundService, fresh);
        if (sounds.Status != Windows.Devices.Bluetooth.GenericAttributeProfile.GattCommunicationStatus.Success)
            return "switched off or out of reach";
        if (sounds.Services.Count == 0) return "it has the old firmware, with no sound in it (or needs pairing again)";
        _soundService = sounds.Services[0];
        var outs = await _soundService.GetCharacteristicsForUuidAsync(SoundOut, fresh);
        var texts = await _device.GetGattServicesForUuidAsync(TextService, fresh);
        if (outs.Characteristics.Count == 0 || texts.Services.Count == 0) return "half of it is missing: " + outs.Status;
        _textService = texts.Services[0];
        var ins = await _textService.GetCharacteristicsForUuidAsync(TextIn, fresh);
        if (ins.Characteristics.Count == 0) return "it won't take orders: " + ins.Status;
        _sound = outs.Characteristics[0];
        _text = ins.Characteristics[0];
        _sound.ValueChanged += Came;
        var agreed = await _sound.WriteClientCharacteristicConfigurationDescriptorAsync(
            Windows.Devices.Bluetooth.GenericAttributeProfile.GattClientCharacteristicConfigurationDescriptorValue.Notify);
        if (agreed != Windows.Devices.Bluetooth.GenericAttributeProfile.GattCommunicationStatus.Success)
            return "it won't send its sound: " + agreed;
        _log($"cartridge: packets of {_session.MaxPduSize - 3} bytes");
        return "connected";
    }

    void Came(Windows.Devices.Bluetooth.GenericAttributeProfile.GattCharacteristic from,
        Windows.Devices.Bluetooth.GenericAttributeProfile.GattValueChangedEventArgs e)
    {
        var bytes = new byte[e.CharacteristicValue.Length];
        Windows.Storage.Streams.DataReader.FromBuffer(e.CharacteristicValue).ReadBytes(bytes);
        Packet?.Invoke(bytes);
    }

    void Drop()
    {
        if (_sound != null) _sound.ValueChanged -= Came;
        _sound = _text = null;
        _soundService?.Dispose();
        _textService?.Dispose();
        _session?.Dispose();
        _device?.Dispose();
        _soundService = _textService = null;
        _session = null;
        _device = null;
    }

    public async Task Listen(bool on)
    {
        var text = _text ?? throw new Exception("no cartridge");
        var w = new Windows.Storage.Streams.DataWriter();
        w.WriteString(on ? "listen on\n" : "listen off\n");
        await text.WriteValueAsync(w.DetachBuffer(),
            Windows.Devices.Bluetooth.GenericAttributeProfile.GattWriteOption.WriteWithResponse);
    }
}
#endif
