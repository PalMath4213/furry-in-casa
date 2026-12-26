// Furry in Casa in una finestra propria. Il gioco è quello online, quindi resta sempre aggiornato
// e gioca con chi usa il browser; senza rete parte l'ultima copia salvata da sw.js.
const { app, BrowserWindow, shell, session } = require('electron');
const path = require('path');

const SITO = 'https://palmath4213.github.io';
const GIOCO = SITO + '/furry-in-casa/';
const nostra = u => u === GIOCO || [...'?#'].some(c => u.startsWith(GIOCO + c));
let finestra;

function apri() {
  finestra = new BrowserWindow({
    width: 1280, height: 800, minWidth: 480, minHeight: 360,
    title: 'Furry in Casa', backgroundColor: '#14101f', icon: path.join(__dirname, 'icona.png'),
    webPreferences: { contextIsolation: true, nodeIntegration: false, sandbox: true, spellcheck: false, backgroundThrottling: false },
  });
  finestra.removeMenu();
  const w = finestra.webContents;

  // Gli altri siti vanno nel browser.
  const fuori = u => { if (u.startsWith('https://')) shell.openExternal(u); };
  w.setWindowOpenHandler(({ url }) => { fuori(url); return { action: 'deny' }; });
  w.on('will-navigate', e => { if (!nostra(e.url) && !e.url.startsWith('file:')) { e.preventDefault(); fuori(e.url); } });

  w.on('before-input-event', (e, t) => {
    if (t.type !== 'keyDown') return;
    if (t.key === 'F11') { e.preventDefault(); finestra.setFullScreen(!finestra.isFullScreen()); }
    // ricaricare o chiudere per sbaglio con Ctrl mentre si cammina con W
    else if ((t.control || t.meta) && ['r', 'w', '+', '-', '0'].includes(t.key.toLowerCase())) e.preventDefault();
  });

  // Prima apertura senza internet.
  w.on('did-fail-load', (e, codice, testo, url, principale) => {
    if (principale && codice !== -3 && !url.startsWith('file:')) finestra.loadFile('senza-rete.html');
  });
  // L'app parte già senza rete: la copia da scaricare non serve.
  w.on('dom-ready', () => w.insertCSS('#bOff{display:none!important}'));
  finestra.loadURL(GIOCO);
}

app.setAppUserModelId('org.palmath.FurryInCasa'); // Windows: icona giusta nella barra
// Windows: il firewall può bloccare i nomi .local con cui Chromium nasconde l'indirizzo nella rete di casa,
// e due PC della stessa rete non si troverebbero. Così l'indirizzo locale lo vede chi è nella stanza.
if (process.platform === 'win32') app.commandLine.appendSwitch('disable-features', 'WebRtcHideLocalIpsWithMdns');
if (!app.requestSingleInstanceLock()) app.quit();
else {
  app.on('second-instance', () => { if (finestra) { if (finestra.isMinimized()) finestra.restore(); finestra.focus(); } });
  app.on('window-all-closed', () => app.quit());
  app.whenReady().then(() => {
    const si = new Set(['pointerLock', 'fullscreen', 'clipboard-sanitized-write', 'screen-wake-lock']);
    const s = session.defaultSession;
    s.setPermissionRequestHandler((w, p, fatto) => fatto(si.has(p) && w.getURL().startsWith(SITO)));
    s.setPermissionCheckHandler((w, p, origine) => si.has(p) && origine.startsWith(SITO));
    apri();
  });
}
