const { test, expect } = require('@playwright/test');
const { novoUsuario, cadastrarPelaTela } = require('./apoio');

test('cadastro, logout e login de volta', async ({ page }) => {
    const ana = novoUsuario('Ana');
    await cadastrarPelaTela(page, ana);

    await expect(page.locator('.user-name')).toHaveText('Ana');
    await expect(page.getByText('Você ainda não participa de nenhum grupo')).toBeVisible();

    await page.getByRole('link', { name: 'Sair' }).click();
    await expect(page).toHaveURL(/login\.html$/);

    await page.locator('#entrar-email').fill(ana.email.toUpperCase());
    await page.locator('#entrar-senha').fill(ana.senha);
    await page.getByRole('button', { name: 'Entrar', exact: true }).click();

    await expect(page).toHaveURL(/app\.html#grupos$/);
    await expect(page.locator('.user-name')).toHaveText('Ana');
});

test('senha errada mostra o erro e não entra', async ({ page }) => {
    const bruno = novoUsuario('Bruno');
    await cadastrarPelaTela(page, bruno);
    await page.getByRole('link', { name: 'Sair' }).click();
    await expect(page).toHaveURL(/login\.html$/);

    const mensagem = page.waitForEvent('dialog').then(async dialogo => {
        const texto = dialogo.message();
        await dialogo.accept();
        return texto;
    });

    await page.locator('#entrar-email').fill(bruno.email);
    await page.locator('#entrar-senha').fill('senha-errada');
    await page.getByRole('button', { name: 'Entrar', exact: true }).click();

    expect(await mensagem).toBe('Credenciais inválidas');
    await expect(page).toHaveURL(/login\.html$/);
});

test('área logada redireciona para o login sem sessão', async ({ page }) => {
    await page.goto('/app.html#perfil');
    await expect(page).toHaveURL(/login\.html$/);
});

test('usuário já logado que abre o login vai direto para o app', async ({ page }) => {
    await cadastrarPelaTela(page, novoUsuario('Carla'));
    await page.goto('/login.html');
    await expect(page).toHaveURL(/app\.html#grupos$/);
});
