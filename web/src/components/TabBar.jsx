import { Layers, Search, Settings, Video } from "lucide-react";

const TABS = [
  { id: "find", label: "Find", Icon: Search },
  { id: "items", label: "My Items", Icon: Layers },
  { id: "record", label: "Record", Icon: Video },
  { id: "settings", label: "Settings", Icon: Settings },
];

export function TabBar({ selectedTab, selectTab }) {
  return (
    <nav className="tab-bar">
      <div className="tab-bar-inner">
        {TABS.map(({ id, label, Icon }) => (
          <button
            key={id}
            className={id === selectedTab ? "tab-button selected" : "tab-button"}
            aria-current={id === selectedTab ? "page" : undefined}
            onClick={() => selectTab(id)}
          >
            <Icon size={22} strokeWidth={2.2} />
            {label}
          </button>
        ))}
      </div>
    </nav>
  );
}
