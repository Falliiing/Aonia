const fs = require('node:fs/promises');
const path = require('node:path');
const sharp = require('sharp');

const root = path.resolve(__dirname, '..');
const android = 'android/app/src/main/res';
const mac = 'macos/Runner/Assets.xcassets/AppIcon.appiconset';

function png(svg, size) {
  return sharp(Buffer.from(svg), { density: 288 })
    .resize(size, size, { kernel: 'lanczos3' }).png().toBuffer();
}

async function save(name, bytes) {
  const file = path.join(root, name);
  await fs.mkdir(path.dirname(file), { recursive: true });
  await fs.writeFile(file, bytes);
}

async function main() {
  const svg = await fs.readFile(path.join(root, 'assets/brand/aonia.svg'), 'utf8');
  const sizes = [16, 20, 24, 32, 40, 48, 64, 128, 256];
  const images = await Promise.all(sizes.map(size => png(svg, size)));
  const index = Buffer.alloc(6 + sizes.length * 16);
  index.writeUInt16LE(1, 2);
  index.writeUInt16LE(sizes.length, 4);
  let offset = index.length;
  for (const [number, size] of sizes.entries()) {
    const entry = 6 + 16 * number;
    index[entry] = index[entry + 1] = size === 256 ? 0 : size;
    index.writeUInt16LE(1, entry + 4);
    index.writeUInt16LE(32, entry + 6);
    index.writeUInt32LE(images[number].length, entry + 8);
    index.writeUInt32LE(offset, entry + 12);
    offset += images[number].length;
  }
  await save('windows/runner/resources/app_icon.ico', Buffer.concat([index, ...images]));
  await save('assets/brand/aonia.png', images.at(-1));
  for (const size of [16, 32, 64, 128, 256, 512, 1024]) {
    await save(`${mac}/app_icon_${size}.png`, await png(svg, size));
  }
  for (const [density, size] of Object.entries({ mdpi: 48, hdpi: 72, xhdpi: 96, xxhdpi: 144, xxxhdpi: 192 })) {
    await save(`${android}/mipmap-${density}/ic_launcher.png`, await png(svg, size));
  }
  const start = svg.indexOf('<g id="mascot">');
  if (start < 0) throw Error('Missing mascot layer in the master SVG');
  const mascot = svg.slice(start, svg.lastIndexOf('</svg>'));
  const foreground = `<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="-48 -50 352 352">${mascot}</svg>`;
  await save(`${android}/drawable-xxxhdpi/aonia_foreground.png`, await png(foreground, 432));
}

main().catch(error => { console.error(error); process.exitCode = 1; });
