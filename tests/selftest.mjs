// AVR-Simulator-Toolchain: the self test (the last step of the build)
// Carpenter Software, MIT (this file)
//
// Compiles test sketches with the WebAssembly tools the build just made,
// the same four steps the site's compiler runs in the browser:
//   cc1plus      C++ to AVR assembly
//   avr-as       assembly to an object
//   avr-ld       the object with the Arduino core and libraries
//   avr-objcopy  the program as Intel HEX
// A sketch passes when every step ends with 0 and its program fits the
// Uno's 32,256 bytes of flash. Usage: node tests/selftest.mjs dist/avr

import { readFile, readdir } from "node:fs/promises";
import { join, resolve } from "node:path";
import { pathToFileURL } from "node:url";

const AVR = resolve(process.argv[2] || "dist/avr");
const TOOLS = join(AVR, "tools");
const ASSETS = join(AVR, "assets");
const SKETCHES = new URL("./sketches/", import.meta.url);

// The flags the site uses for the Uno
const DEFINES = ["-D__AVR_ATmega328P__",
  "-D__AVR_DEVICE_NAME__=atmega328p", "-DF_CPU=16000000L",
  "-DARDUINO=10819", "-DARDUINO_AVR_UNO", "-DARDUINO_ARCH_AVR"];
const INCLUDES = ["-I/arduino/core", "-I/arduino/variant",
  "-isystem", "/sysroot/avr/include", "-isystem",
  "/sysroot/gcc/include"];

const manifest = JSON.parse(await readFile(join(ASSETS, "manifest.json"),
  "utf8"));

// Writes asset files into a tool's file system
async function load(FS, paths, from) {
  for (const p of paths) {
    const data = await readFile(join(ASSETS, (from || "") + p));
    FS.mkdirTree(p.slice(0, p.lastIndexOf("/")));
    FS.writeFile(p, data);
  }
}

// Runs one tool; returns its exit code, its file system, its messages
async function run(tool, args, prepare) {
  const url = pathToFileURL(join(TOOLS, tool + ".mjs")).href;
  const factory = (await import(url)).default;
  const lines = [];
  const say = (t) => lines.push("[" + tool + "] " + t);
  const binary = await readFile(join(TOOLS, tool + ".wasm"));
  const mod = await factory({ noInitialRun: true, print: say,
    printErr: say, wasmBinary: binary });
  await prepare(mod.FS);
  let code;
  try {
    code = mod.callMain(args);
  } catch (e) {
    code = e && typeof e.status === "number" ? e.status : 1;
    say(String(e && e.message || e));
  }
  return { code, FS: mod.FS, lines };
}

// The flash bytes of an Intel HEX text
function flashBytes(hex) {
  let n = 0;
  for (const line of hex.split(/\r?\n/)) {
    if (line.startsWith(":") && line.substr(7, 2) === "00") {
      n += parseInt(line.substr(1, 2), 16);
    }
  }
  return n;
}

// One sketch to Intel HEX; throws with the tools' messages on a failure
async function build(source) {
  const libs = manifest.libraries.filter((l) =>
    new RegExp("#\\s*include\\s*[<\"]" + l.header.replace(".", "\\.") +
      "[>\"]").test(source));
  const dirs = ["/arduino/core/", "/arduino/variant/", "/sysroot/"]
    .concat(libs.map((l) => l.dir.replace(/src$/, "")));
  const headers = manifest.headerFiles.filter((h) =>
    dirs.some((d) => h.startsWith(d)));
  const check = (step, r) => {
    if (r.code !== 0) {
      throw new Error(step + " ended with " + r.code + "\n" +
        r.lines.join("\n"));
    }
  };

  const cc = await run("cc1plus", ["-quiet", "-mmcu=avr5", ...DEFINES,
    ...INCLUDES, ...libs.map((l) => "-I" + l.dir), "-Os",
    "-std=gnu++11", "-fpermissive", "-fno-exceptions",
    "-fno-threadsafe-statics", "-ffunction-sections",
    "-fdata-sections", "-w", "/sketch.cpp", "-o", "/sketch.s"],
  async (FS) => {
    await load(FS, headers, "/fs");
    FS.writeFile("/sketch.cpp", source);
  });
  check("cc1plus", cc);

  const as = await run("avr-as", ["-mmcu=avr5", "-mno-skip-bug",
    "/sketch.s", "-o", "/sketch.o"], async (FS) => {
    FS.writeFile("/sketch.s", cc.FS.readFile("/sketch.s"));
  });
  check("avr-as", as);

  const objects = manifest.core.concat(...libs.map((l) => l.objects));
  const ld = await run("avr-ld", ["-mavr5", "-T",
    manifest.linkerScript, "-Tdata", "0x800100", "--gc-sections",
    manifest.startup, "/sketch.o", ...objects, "--start-group",
    ...manifest.link, "--end-group", "-o", "/sketch.elf"],
  async (FS) => {
    await load(FS, [manifest.startup, manifest.linkerScript,
      ...manifest.link, ...objects]);
    FS.writeFile("/sketch.o", as.FS.readFile("/sketch.o"));
  });
  check("avr-ld", ld);

  const oc = await run("avr-objcopy", ["-O", "ihex", "-R", ".eeprom",
    "/sketch.elf", "/sketch.hex"], async (FS) => {
    FS.writeFile("/sketch.elf", ld.FS.readFile("/sketch.elf"));
  });
  check("avr-objcopy", oc);
  return flashBytes(oc.FS.readFile("/sketch.hex", { encoding: "utf8" }));
}

let failed = 0;
const names = (await readdir(SKETCHES)).filter((n) => n.endsWith(".ino"))
  .sort();
for (const name of names) {
  const source = await readFile(new URL(name, SKETCHES), "utf8");
  try {
    const flash = await build(source);
    const ok = flash > 0 && flash <= 32256;
    if (!ok) failed++;
    console.log((ok ? "PASS " : "FAIL ") + name + ": " + flash + " bytes");
  } catch (e) {
    failed++;
    console.log("FAIL " + name + ": " + e.message);
  }
}
console.log(names.length - failed + " of " + names.length + " passed");
process.exit(failed ? 1 : 0);
