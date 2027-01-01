# Xbox dev mode probe

A small UWP app with a WebView2 in it, to find out whether a dev mode app set as a Game gives the web build more memory
than Edge does. Buttons: a memory test, a speed test, and the web builds served by the PC (the address is typed on the
console, never stored here). Built by `.github/workflows/xbox-probe.yml`; the package is in the run's artifacts.
The certificate it signs with is made fresh on the build machine and thrown away.
