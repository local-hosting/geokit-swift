#!/usr/bin/env node
/**
 * Swift repo layout smoke (delegates shared parity domains to geokit when present).
 */
import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { join, resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const swiftRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const geokitScript = join(swiftRoot, '../geokit/scripts/check-folder-layout.mjs');

if (existsSync(geokitScript)) {
  const r = spawnSync(process.execPath, [geokitScript], { stdio: 'inherit' });
  process.exit(r.status ?? 1);
}

const required = [
  'Sources/GeoKitCore/Utils',
  'Sources/GeoKitUI/Components',
  'Sources/GeoKitContract',
];
const missing = required.filter((rel) => !existsSync(join(swiftRoot, rel)));
if (missing.length > 0) {
  console.error('[check-folder-layout] missing:\n' + missing.map((m) => `  - ${m}`).join('\n'));
  process.exit(1);
}
console.log('[check-folder-layout] ok (geokit sibling not found; swift-only)');