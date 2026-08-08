import { build } from "esbuild";

// @copilotkit/runtime calls createRequire(import.meta.url). Bundled to CJS that
// would be createRequire(undefined) and the Lambda dies on cold start, so point
// import.meta.url at the bundle's own path.
await build({
  entryPoints: ["src/index.ts"],
  bundle: true,
  platform: "node",
  target: "node20",
  format: "cjs",
  outfile: "dist/index.js",
  banner: {
    js: "const __import_meta_url = require('node:url').pathToFileURL(__filename).href;",
  },
  define: { "import.meta.url": "__import_meta_url" },
});
