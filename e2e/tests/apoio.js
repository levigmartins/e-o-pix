const { expect } = require('@playwright/test');

let contador = 0;

function novoUsuario(nome) {
    contador += 1;
    const id = `${Date.now()}${process.pid}${contador}`;
    return {
        nome,
        email: `${nome.toLowerCase()}.${id}@e2e.com`,
        senha: 'segredo123',
        chavePix: `${nome.toLowerCase()}.${id}@pix.com`
    };
}

async function cadastrarPelaTela(page, usuario) {
    await page.goto('/login.html');
    await page.getByRole('tab', { name: 'Criar conta' }).click();
    await page.getByLabel('Nome completo').fill(usuario.nome);
    await page.locator('#criar-email').fill(usuario.email);
    await page.locator('#criar-senha').fill(usuario.senha);
    await page.getByLabel('Chave Pix padrão').fill(usuario.chavePix);
    await page.getByRole('button', { name: 'Criar conta' }).click();
    await expect(page).toHaveURL(/app\.html#grupos$/);
}

async function cadastrarPelaApi(page, usuario) {
    const resp = await page.request.post('/api/auth/register', {
        data: {
            nome: usuario.nome,
            email: usuario.email,
            password: usuario.senha,
            chave_pix: usuario.chavePix
        }
    });
    expect(resp.status()).toBe(201);
    await page.goto('/app.html#grupos');
    await expect(page.locator('.user-name')).toHaveText(usuario.nome);
}

async function criarGrupo(page, nome) {
    await page.goto('/app.html#grupos');
    await page.getByLabel('Nome do grupo').fill(nome);
    await page.getByRole('button', { name: 'Criar grupo' }).click();
    await expect(page.locator('#page-title')).toHaveText(nome);
    const info = await page.locator('.grupo-header .texto-suave strong').textContent();
    return info.trim();
}

async function entrarNoGrupo(page, codigo, nomeGrupo) {
    await page.goto('/app.html#grupos');
    await page.getByLabel('Código de convite').fill(codigo);
    await page.getByRole('button', { name: 'Entrar no grupo' }).click();
    await expect(page.locator('#page-title')).toHaveText(nomeGrupo);
}

async function adicionarDespesa(page, { descricao, valor, participantes }) {
    await page.getByRole('button', { name: '+ Adicionar despesa' }).click();
    await expect(page.locator('#page-title')).toHaveText('Nova despesa');
    await page.getByLabel('Descrição').fill(descricao);
    await page.getByLabel('Valor (R$)').fill(valor);

    for (const nome of participantes) {
        await page.locator('.btn-participante', { hasText: nome }).click();
    }

    await page.getByRole('button', { name: 'Salvar despesa' }).click();
    await expect(page.locator('.card-despesa', { hasText: descricao })).toBeVisible();
}

module.exports = { novoUsuario, cadastrarPelaTela, cadastrarPelaApi, criarGrupo, entrarNoGrupo, adicionarDespesa };
