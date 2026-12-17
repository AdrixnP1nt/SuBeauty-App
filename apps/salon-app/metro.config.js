const { getDefaultConfig } = require('expo/metro-config');
const path = require('path');

const projectRoot = __dirname;
const monorepoRoot = path.resolve(projectRoot, '../..');

const config = getDefaultConfig(projectRoot);

// Permite a Metro ver todo el monorepo (packages/shared, etc.)
config.watchFolders = [monorepoRoot];

// Resuelve node_modules primero en la app, luego en la raíz del monorepo
config.resolver.nodeModulesPaths = [
  path.resolve(projectRoot, 'node_modules'),
  path.resolve(monorepoRoot, 'node_modules'),
];

// Alias directo para @subeauty/shared
config.resolver.extraNodeModules = {
  '@subeauty/shared': path.resolve(monorepoRoot, 'packages/shared/src/index.ts'),
};

module.exports = config;
