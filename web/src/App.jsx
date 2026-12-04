import { useEffect, useState } from "react";
import { TabBar } from "./components/TabBar.jsx";
import { createWebUserId, questionAbout, starterItems } from "./lib/trackedItems.js";
import { usePhoneRecorder } from "./recording/usePhoneRecorder.js";
import { FindScreen } from "./screens/FindScreen.jsx";
import { ItemDetailScreen } from "./screens/ItemDetailScreen.jsx";
import { ItemsScreen } from "./screens/ItemsScreen.jsx";
import { RecordScreen } from "./screens/RecordScreen.jsx";
import { SettingsScreen } from "./screens/SettingsScreen.jsx";
import { WelcomeScreen } from "./screens/WelcomeScreen.jsx";
import { useItemSightings } from "./state/useItemSightings.js";
import { useLocalStorageState } from "./state/useLocalStorageState.js";
import { useSightingChat } from "./state/useSightingChat.js";

export default function App() {
  const [userName, setUserName] = useLocalStorageState("userName", null);
  const [userId, setUserId] = useLocalStorageState("userID", createWebUserId);
  const [theme, setTheme] = useLocalStorageState("theme", "dark");
  const [items, setItems] = useLocalStorageState("trackedItems", starterItems);
  const [selectedTab, setSelectedTab] = useState("find");
  const [openItemId, setOpenItemId] = useState(null);
  const { sightingsByItemName, dismissSighting } = useItemSightings(userId, items.map((item) => item.name));
  const chat = useSightingChat(userId);
  const recorder = usePhoneRecorder(userId);

  useEffect(() => {
    document.documentElement.dataset.theme = theme;
  }, [theme]);

  useEffect(() => {
    window.scrollTo(0, 0);
  }, [selectedTab, openItemId]);

  if (userName === null) return <WelcomeScreen enter={setUserName} />;

  function selectTab(tab) {
    setSelectedTab(tab);
    setOpenItemId(null);
  }

  function askAbout(itemName) {
    selectTab("find");
    chat.send(questionAbout(itemName));
  }

  function signOut() {
    recorder.stop();
    chat.startOver();
    setItems(starterItems());
    selectTab("find");
    setUserName(null);
  }

  const openRecord = () => selectTab("record");
  const openItem = items.find((item) => item.id === openItemId);
  const screens = {
    find: (
      <FindScreen
        userName={userName}
        items={items}
        sightingsByItemName={sightingsByItemName}
        chat={chat}
        recorderStatus={recorder.status}
        openRecord={openRecord}
      />
    ),
    items: openItem ? (
      <ItemDetailScreen
        item={openItem}
        sightings={sightingsByItemName[openItem.name] ?? []}
        goBack={() => setOpenItemId(null)}
        findNow={() => askAbout(openItem.name)}
        notIt={dismissSighting}
        remove={() => {
          setItems(items.filter((item) => item.id !== openItem.id));
          setOpenItemId(null);
        }}
      />
    ) : (
      <ItemsScreen
        items={items}
        sightingsByItemName={sightingsByItemName}
        recorderStatus={recorder.status}
        openRecord={openRecord}
        openItem={setOpenItemId}
        addItem={(item) => setItems([...items, item])}
      />
    ),
    record: <RecordScreen recorder={recorder} />,
    settings: (
      <SettingsScreen
        userName={userName}
        setUserName={setUserName}
        userId={userId}
        setUserId={setUserId}
        theme={theme}
        setTheme={setTheme}
        recorderStatus={recorder.status}
        openRecord={openRecord}
        signOut={signOut}
      />
    ),
  };

  return (
    <>
      <main className="screen">{screens[selectedTab]}</main>
      <TabBar selectedTab={selectedTab} selectTab={selectTab} />
    </>
  );
}
