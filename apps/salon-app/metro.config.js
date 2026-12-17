const { getDefaultConfig } = require('expo/metro-config');
const path = require('path');

const projectRoot = __dirname;
const monorepoRoot = path.resolve(projectRoot, '../..');

const config = getDefaultConfig(projectRoot);

// Monorepo: Metro necesita ver packages/shared fuera de apps/salon-app.
// watchFolders solo afecta el watcher de desarrollo; no impacta qué instala EAS.
config.watchFolders = [monorepoRoot];

// nodeModulesPaths: busca primero en la app, luego en la raíz del monorepo.
// En EAS ambas carpetas existen porque EAS instala desde la raíz del workspace.
config.resolver.nodeModulesPaths = [
  path.resolve(projectRoot, 'node_modules'),
  path.resolve(monorepoRoot, 'node_modules'),
];

// Alias directo para @subeauty/shared (resuelve sin importar el nodeModulesPaths).
config.resolver.extraNodeModules = {
  '@subeauty/shared': path.resolve(monorepoRoot, 'packages/shared/src/index.ts'),
};

module.exports = config;
