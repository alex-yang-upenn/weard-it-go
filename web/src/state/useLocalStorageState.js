import { useEffect, useState } from "react";

function readStoredValue(key, initialValue) {
  try {
    const storedValue = localStorage.getItem(key);
    if (storedValue !== null) return JSON.parse(storedValue);
  } catch {
    // Storage can be blocked or full; fall back to the initial value.
  }
  return typeof initialValue === "function" ? initialValue() : initialValue;
}

export function useLocalStorageState(key, initialValue) {
  const [value, setValue] = useState(() => readStoredValue(key, initialValue));
  useEffect(() => {
    try {
      localStorage.setItem(key, JSON.stringify(value));
    } catch {
      // Keep working in memory when storage is unavailable.
    }
  }, [key, value]);
  return [value, setValue];
}
