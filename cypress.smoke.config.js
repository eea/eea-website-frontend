// Standalone config for the smoke test, without plugins, so it can run in the
// cypress/included container without the project's node_modules.
module.exports = {
  viewportWidth: 1280,
  defaultCommandTimeout: 8888,
  chromeWebSecurity: false,
  video: false,
  retries: { runMode: 8, openMode: 0 },
  e2e: {
    baseUrl: process.env.CYPRESS_BASE_URL || 'http://localhost:3000',
    specPattern: 'cypress/e2e/smoke.cy.js',
    supportFile: false,
  },
};
