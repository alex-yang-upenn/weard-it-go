import basicSsl from "@vitejs/plugin-basic-ssl";
import react from "@vitejs/plugin-react";
import { defineConfig, loadEnv } from "vite";

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), "");
  const proxy = {
    "/api": {
      target: env.BACKEND_URL || "http://localhost:8000",
      changeOrigin: true,
      rewrite: (path) => path.replace(/^\/api/, ""),
    },
    "/rtc": { target: env.LIVEKIT_URL || "http://localhost:7880", changeOrigin: true, ws: true },
  };
  return { plugins: [react(), basicSsl()], server: { proxy }, preview: { proxy } };
});
