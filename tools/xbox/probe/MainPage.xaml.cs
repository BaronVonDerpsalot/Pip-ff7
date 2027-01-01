using System;
using System.Threading.Tasks;
using Microsoft.Web.WebView2.Core;
using Windows.Storage;
using Windows.System;
using Windows.UI.Xaml;
using Windows.UI.Xaml.Controls;

namespace PipProbe
{
    // Measures what a WebView2 app gets on the console, and opens the web build served by the PC.
    public sealed partial class MainPage : Page
    {
        private const string Port = "8443";
        private readonly ApplicationDataContainer saved = ApplicationData.Current.LocalSettings;
        private string pcHost = "";
        private Task ready;

        public MainPage()
        {
            InitializeComponent();
            Address.Text = saved.Values["address"] as string ?? "";
            Result.Text = saved.Values["last"] is string last ? "Last time: " + last : "";
            var timer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
            timer.Tick += (s, e) => Host.Text = string.Format(
                "This app may use {0:N0} MB and is using {1:N0} MB (the browser's own processes are not counted here). Restart the app to get back from a game.",
                MemoryManager.AppMemoryUsageLimit / 1048576.0, MemoryManager.AppMemoryUsage / 1048576.0);
            timer.Start();
            Loaded += (s, e) => MemoryButton.Focus(FocusState.Programmatic);
        }

        private async Task Start()
        {
            await Web.EnsureCoreWebView2Async();
            var core = Web.CoreWebView2;
            core.SetVirtualHostNameToFolderMapping("probe.example", "web", CoreWebView2HostResourceAccessKind.Deny);
            var watch = await (await Windows.ApplicationModel.Package.Current.InstalledLocation.GetFolderAsync("web")).GetFileAsync("watch.js");
            await core.AddScriptToExecuteOnDocumentCreatedAsync(await FileIO.ReadTextAsync(watch));
            core.WebMessageReceived += (s, e) => Show(e.TryGetWebMessageAsString());
            core.ProcessFailed += (s, e) => Show(string.Format("{0}. The browser part died: {1}, {2}",
                saved.Values["last"] as string ?? "Nothing reported yet", e.ProcessFailedKind, e.Reason));
            // The PC signs its own certificate. Accept it for the address typed here and for nothing else.
            core.ServerCertificateErrorDetected += (s, e) =>
            {
                if (new Uri(e.RequestUri).Host == pcHost) e.Action = CoreWebView2ServerCertificateErrorAction.AlwaysAllow;
            };
            core.NavigationCompleted += (s, e) =>
            {
                if (!e.IsSuccess) Result.Text = "Could not open the page: " + e.WebErrorStatus;
            };
        }

        private void Show(string text)
        {
            Result.Text = text;
            saved.Values["last"] = text;
        }

        private async Task Open(string url)
        {
            try
            {
                if (ready == null) ready = Start();
                await ready;
                Web.CoreWebView2.Navigate(url);
                Web.Focus(FocusState.Programmatic);
            }
            catch (Exception error)
            {
                Show("Failed to start: " + error.Message);
            }
        }

        private async void OnMemory(object sender, RoutedEventArgs e) => await Open("https://probe.example/probe.html#memory");

        private async void OnSpeed(object sender, RoutedEventArgs e) => await Open("https://probe.example/probe.html#speed");

        private async void OnSmall(object sender, RoutedEventArgs e) => await OpenPc("/small/");

        private async void OnDivide(object sender, RoutedEventArgs e) => await OpenPc("/divide.html");

        private async Task OpenPc(string path)
        {
            pcHost = Address.Text.Trim().Replace("https://", "").Replace("http://", "").Split('/', ':')[0];
            if (pcHost.Length == 0)
            {
                Result.Text = "Type the PC's address first.";
                return;
            }
            saved.Values["address"] = pcHost;
            await Open("https://" + pcHost + ":" + Port + path);
        }
    }
}
