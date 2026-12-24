import { cloudflareTest } from "@cloudflare/vitest-plugin";
import { defineConfig } from "vitest/config";

export default defineConfig({
  plugins: [
    cloudflareTest({
      wrangler: { configPath: "./wrangler.jsonc" },
      miniflare: {
        bindings: {
          FIREBASE_PROJECT_ID: "doit-uji",
          MIDTRANS_SERVER_KEY: "kunci-server-uji",
          MIDTRANS_SIGNATURE_KEY: "kunci-tanda-tangan-uji",
          FIREBASE_SERVICE_ACCOUNT: "{}",
        },
      },
    }),
  ],
});
