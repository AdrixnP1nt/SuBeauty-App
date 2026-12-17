const { getDefaultConfig } = require('expo/metro-config');
const path = require('path');

const projectRoot = __dirname;
const monorepoRoot = path.resolve(projectRoot, '../..');

const config = getDefaultConfig(projectRoot);

config.watchFolders = [monorepoRoot];

config.resolver.nodeModulesPaths = [
  path.resolve(projectRoot, 'node_modules'),
  path.resolve(monorepoRoot, 'node_modules'),
];

config.resolver.extraNodeModules = {
  '@subeauty/shared': path.resolve(monorepoRoot, 'packages/shared/src/index.ts'),
};

// Bloquea el codegen de Babel para los archivos fabric/*NativeComponent de react-native-svg.
// Con newArchEnabled=false estos archivos no se usan en runtime pero el plugin
// @react-native/babel-plugin-codegen los procesa igual y falla con props opcionales.
// Los reemplazamos con un módulo vacío en el resolver.
const svgFabricPattern = /react-native-svg[/\\]src[/\\]fabric[/\\].*NativeComponent/;

config.resolver.resolveRequest = (context, moduleName, platform) => {
  if (
    svgFabricPattern.test(moduleName) ||
    (svgFabricPattern.test(context.originModulePath ?? '') && moduleName.includes('NativeComponent'))
  ) {
    return {
      filePath: path.resolve(projectRoot, 'svgFabricStub.js'),
      type: 'sourceFile',
    };
  }
  return context.resolveRequest(context, moduleName, platform);
};

module.exports = config;
