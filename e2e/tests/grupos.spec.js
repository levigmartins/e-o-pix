const { test, expect } = require('@playwright/test');
const { novoUsuario, cadastrarPelaApi, criarGrupo, entrarNoGrupo, adicionarDespesa } = require('./apoio');

test('convite por código e despesa aparecendo em tempo real para o outro membro', async ({ browser }) => {
    const ctxAna = await browser.newContext();
    const ctxBruno = await browser.newContext();
    const ana = await ctxAna.newPage();
    const bruno = await ctxBruno.newPage();

    await cadastrarPelaApi(ana, novoUsuario('Ana'));
    await cadastrarPelaApi(bruno, novoUsuario('Bruno'));

    const codigo = await criarGrupo(ana, 'Viagem E2E');
    expect(codigo).toMatch(/^[A-Z0-9]{6}$/);

    await entrarNoGrupo(bruno, codigo.toLowerCase(), 'Viagem E2E');
    await expect(bruno.locator('.grupo-header')).toContainText('2 membros');
    await expect(ana.locator('.grupo-header')).toContainText('2 membros');

    await adicionarDespesa(ana, { descricao: 'Pizza', valor: '90,00', participantes: ['Bruno'] });

    const despesaNoBruno = bruno.locator('.card-despesa', { hasText: 'Pizza' });
    await expect(despesaNoBruno).toContainText('R$ 90,00');
    await expect(despesaNoBruno).toContainText('pago por Ana');
    await expect(bruno.locator('.rs-membro-row', { hasText: 'Você' })).toContainText('- R$ 45,00');
    await expect(bruno.locator('.rs-membro-row', { hasText: 'Ana' })).toContainText('+ R$ 45,00');

    await ctxAna.close();
    await ctxBruno.close();
});

test('nova despesa: quem pagou começa como o usuário e o resumo mostra a divisão com centavos', async ({ browser }) => {
    const ctxAna = await browser.newContext();
    const ctxBruno = await browser.newContext();
    const ctxCaio = await browser.newContext();
    const ana = await ctxAna.newPage();
    const bruno = await ctxBruno.newPage();
    const caio = await ctxCaio.newPage();

    await cadastrarPelaApi(ana, novoUsuario('Ana'));
    await cadastrarPelaApi(bruno, novoUsuario('Bruno'));
    await cadastrarPelaApi(caio, novoUsuario('Caio'));

    const codigo = await criarGrupo(ana, 'República');
    await entrarNoGrupo(bruno, codigo, 'República');
    await entrarNoGrupo(caio, codigo, 'República');

    await caio.goto('/app.html#grupos');
    await caio.locator('.card-grupo', { hasText: 'República' }).click();
    await caio.getByRole('button', { name: '+ Adicionar despesa' }).click();

    await expect(caio.locator('#pagador option:checked')).toHaveText('Você');

    const hoje = new Date().toLocaleDateString('pt-BR', { timeZone: 'America/Sao_Paulo' });
    await expect(caio.getByLabel('Data')).toHaveValue(hoje);

    const campoValor = caio.getByLabel('Valor (R$)');
    await campoValor.pressSequentially('1');
    await expect(campoValor).toHaveValue('0,01');
    await campoValor.pressSequentially('000');
    await expect(campoValor).toHaveValue('10,00');
    await caio.getByRole('button', { name: 'Marcar todos' }).click();
    await expect(caio.locator('#texto-divisao')).toHaveText(/dividido entre 3 pessoas/);
    await expect(caio.locator('#valor-por-pessoa')).toHaveText('R$ 3,33 a R$ 3,34 cada');

    await caio.getByLabel('Valores diferentes por pessoa').check();
    await caio.locator('.input-cota').nth(0).pressSequentially('500');
    await expect(caio.locator('.input-cota').nth(0)).toHaveValue('5,00');
    await caio.locator('.input-cota').nth(1).pressSequentially('300');
    await expect(caio.locator('#valor-por-pessoa')).toHaveText('Faltam R$ 2,00');
    await caio.locator('.input-cota').nth(2).pressSequentially('200');
    await expect(caio.locator('#valor-por-pessoa')).toHaveText('Valores conferem');

    await caio.getByLabel('Descrição').fill('Mercado');
    await caio.getByRole('button', { name: 'Salvar despesa' }).click();

    const card = caio.locator('.card-despesa', { hasText: 'Mercado' });
    await expect(card).toContainText('valores por pessoa');
    await expect(card).toContainText('pago por Você');

    await ctxAna.close();
    await ctxBruno.close();
    await ctxCaio.close();
});

test('valor da despesa aceita milhar e ignora letras', async ({ page }) => {
    await cadastrarPelaApi(page, novoUsuario('Fabi'));
    await criarGrupo(page, 'Reforma');
    await page.getByRole('button', { name: '+ Adicionar despesa' }).click();

    const campoValor = page.getByLabel('Valor (R$)');
    await campoValor.pressSequentially('12a34b567');
    await expect(campoValor).toHaveValue('12.345,67');
    await expect(page.locator('#texto-divisao')).toHaveText('R$ 12.345,67 dividido entre 1 pessoa');

    await page.getByLabel('Descrição').fill('Material');
    await page.getByRole('button', { name: 'Salvar despesa' }).click();
    await expect(page.locator('.card-despesa', { hasText: 'Material' })).toContainText('R$ 12.345,67');
});

test('data da despesa é digitada como DD/MM/AAAA e datas inexistentes são recusadas', async ({ page }) => {
    await cadastrarPelaApi(page, novoUsuario('Gabi'));
    await criarGrupo(page, 'Mercado');
    await page.getByRole('button', { name: '+ Adicionar despesa' }).click();

    await page.getByLabel('Descrição').fill('Feira');
    await page.getByLabel('Valor (R$)').fill('35,00');

    const campoData = page.getByLabel('Data');
    await campoData.fill('');
    await campoData.pressSequentially('31022026');
    await expect(campoData).toHaveValue('31/02/2026');

    const alerta = page.waitForEvent('dialog').then(async dialogo => {
        const texto = dialogo.message();
        await dialogo.accept();
        return texto;
    });
    await page.getByRole('button', { name: 'Salvar despesa' }).click();
    expect(await alerta).toBe('Informe uma data válida no formato DD/MM/AAAA.');

    await campoData.fill('');
    await campoData.pressSequentially('05122026');
    await expect(campoData).toHaveValue('05/12/2026');
    await page.getByRole('button', { name: 'Salvar despesa' }).click();

    await expect(page.locator('.card-despesa', { hasText: 'Feira' }).locator('.despesa-data')).toHaveText('05/12/2026');
});

test('código de convite inválido mostra a mensagem do servidor', async ({ page }) => {
    await cadastrarPelaApi(page, novoUsuario('Dani'));
    await page.getByLabel('Código de convite').fill('ZZZZZZ');
    await page.getByRole('button', { name: 'Entrar no grupo' }).click();
    await expect(page.locator('#feedback-entrar-codigo')).toHaveText('Código de convite inválido');
});

test('link de convite leva ao grupo depois do login', async ({ browser }) => {
    const ctxAna = await browser.newContext();
    const ctxBruno = await browser.newContext();
    const ana = await ctxAna.newPage();
    const bruno = await ctxBruno.newPage();

    await cadastrarPelaApi(ana, novoUsuario('Ana'));
    const codigo = await criarGrupo(ana, 'Churrasco');

    await bruno.goto(`/app.html#convite/${codigo}`);
    await expect(bruno).toHaveURL(/login\.html$/);

    const usuario = novoUsuario('Bruno');
    await bruno.getByRole('tab', { name: 'Criar conta' }).click();
    await bruno.getByLabel('Nome completo').fill(usuario.nome);
    await bruno.locator('#criar-email').fill(usuario.email);
    await bruno.locator('#criar-senha').fill(usuario.senha);
    await bruno.getByLabel('Chave Pix padrão').fill(usuario.chavePix);
    await bruno.getByRole('button', { name: 'Criar conta' }).click();

    await expect(bruno.locator('#page-title')).toHaveText('Churrasco');
    await expect(bruno.locator('.grupo-header')).toContainText('2 membros');

    await ctxAna.close();
    await ctxBruno.close();
});
