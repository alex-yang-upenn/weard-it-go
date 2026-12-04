export function createTrackedItem(name, icon, photoDataUrl = null) {
  return { id: crypto.randomUUID(), name, icon, photoDataUrl };
}

export function starterItems() {
  return [
    createTrackedItem("Keys", "key"),
    createTrackedItem("Wallet", "wallet"),
    createTrackedItem("Phone", "phone"),
    createTrackedItem("Glasses", "glasses"),
    createTrackedItem("Water bottle", "bottle"),
  ];
}

export function questionAbout(itemName) {
  return `Where did I leave my ${itemName.toLowerCase()}?`;
}

export function createWebUserId() {
  return `web-${crypto.randomUUID().slice(0, 8)}`;
}
