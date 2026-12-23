import { describe, test, expect } from 'vitest';
import * as fs from 'fs';
import * as path from 'path';

// The product was renamed from Pixel Buddy to Breakpip. These identifiers must not follow the
// name: existing installs, their settings and published download links depend on them.
const read = (file: string): string => fs.readFileSync(path.resolve(__dirname, '../../..', file), 'utf8');

describe('identifiers kept across the rename', () => {
  test('settings stay in the same userData folder', () => {
    // Electron names the folder after package.json (productName first, then name);
    // electron-builder.yml's productName does not reach it.
    const pkg = JSON.parse(read('package.json'));
    expect(pkg.name).toBe('pixel-buddy');
    expect(pkg.productName).toBeUndefined();
    expect(read('electron-builder.yml')).not.toContain('extraMetadata');
  });

  test('app id, executable, installer names and release feed are unchanged', () => {
    const builder = read('electron-builder.yml');
    expect(builder).toContain('appId: com.pixelbuddy.desktop');
    expect(builder).toContain('executableName: pixel-buddy');
    expect(builder).toContain('repo: pixel-buddy');
    expect(builder.match(/artifactName: pixel-buddy-/g)).toHaveLength(4);
    expect(read('src/main/app.ts')).toContain("setAppUserModelId('com.pixelbuddy')");
  });
});
