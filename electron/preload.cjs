'use strict';

const { contextBridge, ipcRenderer } = require('electron');
const authListeners = new Set();
const queuedCallbacks = [];

ipcRenderer.on('inspiro:auth-callback', (_event, callbackUrl) => {
  if (authListeners.size === 0) {
    queuedCallbacks.push(callbackUrl);
    return;
  }
  for (const listener of authListeners) {
    try { listener(callbackUrl); } catch (error) { console.error('Auth callback listener:', error); }
  }
});

contextBridge.exposeInMainWorld('inspiroDesktop', Object.freeze({
  isDesktop: true,
  platform: process.platform,
  openExternal: url => ipcRenderer.invoke('inspiro:open-external', url),
  onAuthCallback: callback => {
    if (typeof callback !== 'function') return () => {};
    authListeners.add(callback);
    while (queuedCallbacks.length) {
      const queuedUrl = queuedCallbacks.shift();
      try { callback(queuedUrl); } catch (error) { console.error('Auth callback listener:', error); }
    }
    return () => authListeners.delete(callback);
  }
}));
