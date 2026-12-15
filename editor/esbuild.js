import esbuild from "esbuild";
import {copyFileSync} from "fs";

function copyFile(sourceFile, targetFile) {
  return {
    name: "copy-file",
    setup(build) {
      build.onEnd(() => copyFileSync(sourceFile, targetFile));
    },
  };
}

const build = {
  entryPoints: ["src/index.js"],
  bundle: true,
  sourcemap: true,
  minify: false,
  target: ["esnext"],
  ignoreAnnotations: true,
  packages: "external",
  // esbuild would write its own mode here. The bundler of the host gives it.
  define: {"process.env.NODE_ENV": "process.env.NODE_ENV"},
  plugins: [
    copyFile("./src/index.d.ts", "./dist/index.d.ts"),
  ],
};

Promise.all([
  // CJS build
  esbuild.build({
    ...build,
    format: "cjs",
    outfile: "dist/index.cjs",
  }),
  // ESM build
  esbuild.build({
    ...build,
    format: "esm",
    outfile: "dist/index.mjs",
  }),
]).catch((e) => {
  console.log(e);
  process.exit(1);
});
