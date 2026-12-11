const { defineConfig, devices } = require('@playwright/test');

const PORTA = 4100;

module.exports = defineConfig({
    testDir: './tests',
    fullyParallel: true,
    retries: 0,
    reporter: [['list'], ['html', { open: 'never' }]],
    use: {
        baseURL: `http://localhost:${PORTA}`,
        locale: 'pt-BR',
        timezoneId: 'America/Sao_Paulo',
        trace: 'retain-on-failure'
    },
    projects: [
        { name: 'chromium', use: { ...devices['Desktop Chrome'] } }
    ],
    webServer: {
        command: 'mix do ecto.create --quiet + ecto.migrate --quiet + phx.server',
        cwd: '../backend',
        env: { DB_NAME: 'backend_e2e', PORT: String(PORTA) },
        url: `http://localhost:${PORTA}/login.html`,
        reuseExistingServer: !process.env.CI,
        timeout: 180000
    }
});
