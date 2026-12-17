const { getDefaultConfig } = require('expo/metro-config');
const path = require('path');

const projectRoot = __dirname;
const monorepoRoot = path.resolve(projectRoot, '../..');

const config = getDefaultConfig(projectRoot);

// Monorepo: Metro necesita ver packages/shared fuera de apps/salon-app
config.watchFolders = [monorepoRoot];

config.resolver.nodeModulesPaths = [
  path.resolve(projectRoot, 'node_modules'),
  path.resolve(monorepoRoot, 'node_modules'),
];

// Alias para @subeauty/shared
config.resolver.extraNodeModules = {
  '@subeauty/shared': path.resolve(monorepoRoot, 'packages/shared/src/index.ts'),
};

module.exports = config;
