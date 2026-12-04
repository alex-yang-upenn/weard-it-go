import { Coffee, Glasses, KeyRound, Milk, Package, ShoppingBag, Smartphone, Wallet } from "lucide-react";

export const ITEM_ICONS = {
  bag: { Icon: ShoppingBag, label: "Bag" },
  key: { Icon: KeyRound, label: "Keys" },
  wallet: { Icon: Wallet, label: "Wallet" },
  glasses: { Icon: Glasses, label: "Glasses" },
  cup: { Icon: Coffee, label: "Cup" },
  bottle: { Icon: Milk, label: "Bottle" },
  phone: { Icon: Smartphone, label: "Phone" },
  other: { Icon: Package, label: "Other" },
};

export function iconForItem(item) {
  return (ITEM_ICONS[item.icon] ?? ITEM_ICONS.other).Icon;
}

export function ItemIcon({ item, size }) {
  const Icon = iconForItem(item);
  return (
    <span className="item-icon" style={{ width: size, height: size, borderRadius: size * 0.28 }} aria-hidden="true">
      {item.photoDataUrl ? <img src={item.photoDataUrl} alt="" /> : <Icon size={size * 0.42} strokeWidth={2.2} />}
    </span>
  );
}
