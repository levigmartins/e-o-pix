const { test, expect } = require('@playwright/test');
const { novoUsuario, cadastrarPelaApi, criarGrupo, entrarNoGrupo, adicionarDespesa } = require('./apoio');

test('fechamento: devedor vê o Pix, credor confirma, criador encerra e o grupo vai para o histórico', async ({ browser }) => {
    const ctxAna = await browser.newContext();
    const ctxBruno = await browser.newContext();
    const ana = await ctxAna.newPage();
    const bruno = await ctxBruno.newPage();

    const dadosAna = novoUsuario('Ana');
    await cadastrarPelaApi(ana, dadosAna);
    await cadastrarPelaApi(bruno, novoUsuario('Bruno'));

    const codigo = await criarGrupo(ana, 'Show');
    await entrarNoGrupo(bruno, codigo, 'Show');
    await ana.reload();
    await adicionarDespesa(ana, { descricao: 'Ingressos', valor: '200', participantes: ['Bruno'] });

    await bruno.getByRole('button', { name: 'Ver fechamento' }).click();
    await expect(bruno.locator('#page-title')).toHaveText('Fechamento · Show');
    const transferenciaBruno = bruno.locator('.transferencia-item');
    await expect(transferenciaBruno).toContainText('Você paga R$ 100,00 para Ana');
    await expect(transferenciaBruno.locator('.pix-chave input')).toHaveValue(dadosAna.chavePix);
    await expect(transferenciaBruno).toContainText('Ana confirma o recebimento');
    await expect(transferenciaBruno.getByRole('button', { name: 'Marcar como pago' })).toHaveCount(0);

    await ana.getByRole('button', { name: 'Ver fechamento' }).click();
    await expect(ana.getByRole('button', { name: 'Encerrar grupo' }).last()).toBeDisabled();
    await ana.getByRole('button', { name: 'Marcar como pago' }).click();

    await expect(ana.locator('.badge-status-fechamento')).toHaveText('✓ Todos os pagamentos confirmados');
    await expect(bruno.locator('.transferencia-item .badge-pago')).toBeVisible();
    await expect(bruno.locator('.pix-box')).toHaveCount(0);

    ana.once('dialog', dialogo => dialogo.accept());
    await ana.locator('.card-encerrar-grupo').getByRole('button', { name: 'Encerrar grupo' }).click();
    await expect(ana.locator('.badge-status-fechamento')).toHaveText('Grupo encerrado');

    await ana.getByRole('link', { name: 'Perfil' }).click();
    const linha = ana.locator('.tabela-saldos tr', { hasText: 'Show' });
    await expect(linha).toContainText('R$ 200,00');
    await linha.getByRole('link', { name: 'Ver extrato' }).click();
    await expect(ana.locator('.grupo-header')).toContainText('somente leitura');
    await expect(ana.getByRole('button', { name: '+ Adicionar despesa' })).toHaveCount(0);

    await ana.getByRole('link', { name: 'Meus grupos' }).first().click();
    await expect(ana.locator('.card-grupo', { hasText: 'Show' })).toHaveCount(0);

    await ctxAna.close();
    await ctxBruno.close();
});

test('perfil: editar dados atualiza o nome na barra lateral', async ({ page }) => {
    await cadastrarPelaApi(page, novoUsuario('Edu'));
    await page.getByRole('link', { name: 'Perfil' }).click();
    await page.getByLabel('Nome completo').fill('Eduardo Silva');
    await page.getByRole('button', { name: 'Salvar alterações' }).click();
    await expect(page.locator('#feedback-salvar-perfil')).toBeVisible();
    await expect(page.locator('.user-name')).toHaveText('Eduardo Silva');
    await expect(page.locator('.user-profile-footer .avatar')).toHaveText('ES');
});
