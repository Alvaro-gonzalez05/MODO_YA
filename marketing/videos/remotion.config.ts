/**
 * Note: When using the Node.JS APIs, the config file
 * doesn't apply. Instead, pass options directly to the APIs.
 *
 * All configuration options: https://remotion.dev/docs/config
 */

import { Config } from "@remotion/cli/config";

Config.setRspack(true);
Config.setVideoImageFormat("jpeg");
Config.setOverwriteOutput(true);

// En este entorno Chrome Headless Shell ya viene instalado (Playwright): no se
// descarga otro.
if (process.env.REMOTION_CHROME) {
  Config.setBrowserExecutable(process.env.REMOTION_CHROME);
}
Config.setChromiumOpenGlRenderer("swangle"); // WebGL por CPU: los objetos 3D se renderizan igual en cualquier máquina
