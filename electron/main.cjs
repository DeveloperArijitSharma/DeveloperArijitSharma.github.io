'use strict';

const { app, BrowserWindow, Menu, ipcMain, session, shell } = require('electron');
const path = require('node:path');

const PROTOCOL = 'lodhainspiro';
const DEFAULT_APP_URL = 'https://developerarijitsharma.github.io/';
const APP_URL = process.env.INSPIRO_APP_URL || DEFAULT_APP_URL;
const APP_ORIGIN = new URL(APP_URL).origin;
const isDevelopment = !app.isPackaged;
const hasSingleInstanceLock = app.requestSingleInstanceLock();
if (!hasSingleInstanceLock) app.quit();

if (new URL(APP_URL).protocol !== 'https:' &&
    !(isDevelopment && ['localhost', '127.0.0.1'].includes(new URL(APP_URL).hostname))) {
  throw new Error('Lodha Inspiro desktop must load an HTTPS application URL.');
}

let mainWindow = null;
const pendingAuthUrls = [];

function parseAuthCallback(rawUrl) {
  try {
    const url = new URL(rawUrl);
    if (url.protocol !== PROTOCOL + ':' || url.hostname !== 'auth' || url.pathname !== '/callback') return null;
    return url.href;
  } catch { return null; }
}

function forwardAuthCallback(rawUrl) {
  const callbackUrl = parseAuthCallback(rawUrl);
  if (!callbackUrl) return;
  if (!mainWindow || mainWindow.isDestroyed()) {
    pendingAuthUrls.push(callbackUrl);
    return;
  }
  mainWindow.webContents.send('inspiro:auth-callback', callbackUrl);
}

function flushAuthCallbacks() {
  if (!mainWindow || mainWindow.isDestroyed()) return;
  while (pendingAuthUrls.length) mainWindow.webContents.send('inspiro:auth-callback', pendingAuthUrls.shift());
}

async function openSafeExternal(rawUrl) {
  const url = new URL(rawUrl);
  if (url.protocol !== 'https:') throw new Error('Only HTTPS links can be opened outside Lodha Inspiro.');
  await shell.openExternal(url.href);
  return { opened: true };
}

ipcMain.handle('inspiro:open-external', async (_event, rawUrl) => openSafeExternal(rawUrl));

function installApplicationMenu() {
  const template = [
    { label: 'Lodha Inspiro', submenu: [{ label: 'About Lodha Inspiro', role: 'about' }, { type: 'separator' }, { role: 'quit' }] },
    { label: 'Edit', submenu: [{ role: 'undo' }, { role: 'redo' }, { type: 'separator' }, { role: 'cut' }, { role: 'copy' }, { role: 'paste' }, { role: 'selectAll' }] },
    { label: 'View', submenu: [{ role: 'reload' }, ...(isDevelopment ? [{ role: 'toggleDevTools' }] : []), { role: 'togglefullscreen' }] },
    { label: 'Window', submenu: [{ role: 'minimize' }, { role: 'close' }] }
  ];
  Menu.setApplicationMenu(Menu.buildFromTemplate(template));
}

function createWindow() {
  mainWindow = new BrowserWindow({
    width: 1420, height: 920, minWidth: 900, minHeight: 620,
    show: false, backgroundColor: '#131413', autoHideMenuBar: process.platform === 'win32',
    webPreferences: {
      preload: path.join(__dirname, 'preload.cjs'),
      contextIsolation: true, nodeIntegration: false, sandbox: true, webSecurity: true,
    }
  });

  mainWindow.once('ready-to-show', () => mainWindow.show());
  mainWindow.webContents.on('did-finish-load', flushAuthCallbacks);
  mainWindow.webContents.setWindowOpenHandler(({ url }) => {
    openSafeExternal(url).catch(error => console.error('External link:', error));
    return { action: 'deny' };
  });
  mainWindow.webContents.on('will-navigate', (event, rawUrl) => {
    let target;
    try { target = new URL(rawUrl); } catch { event.preventDefault(); return; }
    if (target.origin === APP_ORIGIN) return;
    event.preventDefault();
    if (target.protocol === 'https:') openSafeExternal(target.href).catch(error => console.error('External navigation:', error));
  });
  mainWindow.on('closed', () => { mainWindow = null; });
  mainWindow.loadURL(APP_URL);
}

function registerProtocolClient() {
  if (process.defaultApp && process.argv.length >= 2) {
    app.setAsDefaultProtocolClient(PROTOCOL, process.execPath, [path.resolve(process.argv[1])]);
  } else {
    app.setAsDefaultProtocolClient(PROTOCOL);
  }
}

app.on('open-url', (event, rawUrl) => {
  event.preventDefault();
  forwardAuthCallback(rawUrl);
});

app.on('second-instance', (_event, argv) => {
  const callbackUrl = argv.find(value => value.startsWith(PROTOCOL + '://'));
  if (callbackUrl) forwardAuthCallback(callbackUrl);
  if (mainWindow) {
    if (mainWindow.isMinimized()) mainWindow.restore();
    mainWindow.focus();
  }
});

if (hasSingleInstanceLock) {
app.whenReady().then(() => {
  registerProtocolClient();
  app.setAppUserModelId('com.lodhainspiro.desktop');
  installApplicationMenu();
  session.defaultSession.setPermissionRequestHandler((webContents, permission, callback, details) => {
    let requestingOrigin = '';
    try { requestingOrigin = new URL(details.requestingUrl || webContents.getURL()).origin; }
    catch { callback(false); return; }
    const allowedPermission = permission === 'media' || permission === 'notifications';
    callback(requestingOrigin === APP_ORIGIN && allowedPermission);
  });
  createWindow();
  const initialCallback = process.argv.find(value => value.startsWith(PROTOCOL + '://'));
  if (initialCallback) forwardAuthCallback(initialCallback);
  app.on('activate', () => { if (BrowserWindow.getAllWindows().length === 0) createWindow(); });
});
}

app.on('window-all-closed', () => { if (process.platform !== 'darwin') app.quit(); });
