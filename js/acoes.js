/**
 * Alterna a seleção de um participante.
 * Chamado ao clicar em um botão de participante.
 */
function toggleParticipante(botao) {
    botao.classList.toggle('selecionado');
    // Atualiza o resumo da divisão
    const grupoId = window.location.hash.split('/')[1];
    atualizarDivisao(grupoId);
}

/**
 * Marca ou desmarca todos os participantes de uma vez.
 * Se todos estiverem marcados, desmarca todos. Caso contrário, marca todos.
 */
function toggleTodosParticipantes(grupoId) {
    const botoes = document.querySelectorAll('.btn-participante');
    const todosSelecionados = Array.from(botoes).every(b => b.classList.contains('selecionado'));

    botoes.forEach(b => {
        if (todosSelecionados) {
            b.classList.remove('selecionado');
        } else {
            b.classList.add('selecionado');
        }
    });

    atualizarDivisao(grupoId);
}

function atualizarDivisao(grupoId) {
    sincronizarCotas(grupoId);
    atualizarResumoDivisao();
}

function sincronizarCotas(grupoId) {
    const container = document.getElementById('cotas-personalizadas');
    const checkbox = document.getElementById('divisao-personalizada');
    if (!container || !checkbox) return;

    container.hidden = !checkbox.checked;

    const grupo = appState.grupos.find(g => g.id === grupoId);
    const selecionados = Array.from(document.querySelectorAll('.btn-participante.selecionado'))
        .map(b => b.dataset.membroId);

    container.querySelectorAll('.linha-cota').forEach(linha => {
        if (!selecionados.includes(linha.dataset.membroId)) linha.remove();
    });

    selecionados.forEach(id => {
        if (container.querySelector(`.linha-cota[data-membro-id="${id}"]`)) return;

        const membro = grupo && grupo.membros.find(m => String(m.id) === id);
        const linha = document.createElement('div');
        linha.className = 'linha-cota';
        linha.dataset.membroId = id;

        const label = document.createElement('label');
        label.htmlFor = `cota-${id}`;
        label.textContent = membro && membro.id === appState.usuarioLogado.id ? 'Você' : (membro ? membro.nome : '');

        const input = document.createElement('input');
        input.type = 'text';
        input.inputMode = 'numeric';
        input.id = `cota-${id}`;
        input.className = 'input-cota';
        input.placeholder = '0,00';
        input.addEventListener('input', () => {
            aplicarMascaraDinheiro(input);
            atualizarResumoDivisao();
        });

        linha.append(label, input);
        container.appendChild(linha);
    });
}

function atualizarResumoDivisao() {
    const inputValor = document.getElementById('valor');
    const checkbox = document.getElementById('divisao-personalizada');
    const textoDivisao = document.getElementById('texto-divisao');
    const valorPorPessoa = document.getElementById('valor-por-pessoa');

    if (!inputValor || !textoDivisao || !valorPorPessoa) return;

    const valor = reaisParaCentavos(inputValor.value) || 0;
    const qtd = document.querySelectorAll('.btn-participante.selecionado').length;

    if (checkbox && checkbox.checked) {
        const soma = Array.from(document.querySelectorAll('.input-cota'))
            .reduce((acc, input) => acc + (reaisParaCentavos(input.value || 0) || 0), 0);
        const diferenca = valor - soma;

        textoDivisao.textContent = `${formatarMoeda(soma / 100)} de ${formatarMoeda(valor / 100)} distribuídos`;

        if (diferenca === 0) {
            valorPorPessoa.textContent = 'Valores conferem';
            valorPorPessoa.style.color = 'var(--cor-primaria)';
        } else {
            valorPorPessoa.textContent = `${diferenca > 0 ? 'Faltam' : 'Sobram'} ${formatarMoeda(Math.abs(diferenca) / 100)}`;
            valorPorPessoa.style.color = '#D32F2F';
        }
        return;
    }

    if (qtd === 0) {
        textoDivisao.textContent = `${formatarMoeda(valor / 100)} dividido entre 0 pessoas`;
        valorPorPessoa.textContent = `R$ 0,00 cada`;
        valorPorPessoa.style.color = '#D32F2F';
    } else {
        textoDivisao.textContent = `${formatarMoeda(valor / 100)} dividido entre ${qtd} ${qtd === 1 ? 'pessoa' : 'pessoas'}`;
        const menor = Math.floor(valor / qtd);
        valorPorPessoa.textContent = valor % qtd === 0
            ? `${formatarMoeda(menor / 100)} cada`
            : `${formatarMoeda(menor / 100)} a ${formatarMoeda((menor + 1) / 100)} cada`;
        valorPorPessoa.style.color = 'var(--cor-primaria)';
    }
}

async function salvarDespesa(event, grupoId) {
    event.preventDefault();

    const descricao = document.getElementById('descricao').value.trim();
    const valorCentavos = reaisParaCentavos(document.getElementById('valor').value);
    const data = dataParaIso(document.getElementById('data').value);
    const categoria = document.getElementById('categoria').value;
    const pagadorId = Number(document.getElementById('pagador').value);
    const personalizada = document.getElementById('divisao-personalizada')?.checked;

    const selecionados = Array.from(document.querySelectorAll('.btn-participante.selecionado'))
        .map(b => Number(b.dataset.membroId));

    if (selecionados.length === 0) {
        alert('Selecione pelo menos um participante.');
        return;
    }

    if (!valorCentavos || valorCentavos <= 0) {
        alert('Informe um valor válido.');
        return;
    }

    if (!data) {
        alert('Informe uma data válida no formato DD/MM/AAAA.');
        return;
    }

    const participantes = selecionados.map(id => {
        if (!personalizada) return { user_id: id };
        const input = document.getElementById(`cota-${id}`);
        return { user_id: id, cota_centavos: reaisParaCentavos(input && input.value ? input.value : 0) };
    });

    if (personalizada) {
        const soma = participantes.reduce((acc, p) => acc + (p.cota_centavos || 0), 0);
        if (soma !== valorCentavos) {
            alert('A soma dos valores por pessoa deve ser igual ao valor da despesa.');
            return;
        }
    }

    const botao = event.target.querySelector('button[type="submit"]');
    const { ok, dados } = await comBotaoDesabilitado(botao, () => api(`/grupos/${grupoId}/despesas`, {
        method: 'POST',
        body: {
            descricao,
            categoria,
            data,
            valor_centavos: valorCentavos,
            pago_por_id: pagadorId,
            tipo_divisao: personalizada ? 'personalizada' : 'igual',
            participantes
        }
    }));

    if (!ok) {
        alert(mensagemDeErro(dados, 'Não foi possível salvar a despesa.'));
        return;
    }

    await carregarEstadoGrupo(grupoId);
    window.location.hash = `#grupo/${grupoId}`;
}

async function excluirDespesa(grupoId, despesaId) {
    if (!confirm('Excluir esta despesa?')) return;

    const { ok, dados } = await api(`/grupos/${grupoId}/despesas/${despesaId}`, { method: 'DELETE' });

    if (!ok) {
        alert(mensagemDeErro(dados, 'Não foi possível excluir a despesa.'));
        return;
    }

    await carregarEstadoGrupo(grupoId);
    atualizarTelaDoGrupo(grupoId);
}

function aplicarMascaraData(input) {
    const digitos = input.value.replace(/\D/g, '').slice(0, 8);
    const partes = [digitos.slice(0, 2), digitos.slice(2, 4), digitos.slice(4, 8)];
    input.value = partes.filter(p => p !== '').join('/');
}

function dataParaIso(texto) {
    const partes = /^(\d{2})\/(\d{2})\/(\d{4})$/.exec(texto.trim());
    if (!partes) return null;

    const [, dia, mes, ano] = partes;
    const data = new Date(Number(ano), Number(mes) - 1, Number(dia));
    const valida = data.getFullYear() === Number(ano)
        && data.getMonth() === Number(mes) - 1
        && data.getDate() === Number(dia);

    return valida ? `${ano}-${mes}-${dia}` : null;
}

function abrirCalendario() {
    const calendario = document.getElementById('data-calendario');
    const iso = dataParaIso(document.getElementById('data').value);
    if (iso) calendario.value = iso;

    if (calendario.showPicker) {
        calendario.showPicker();
    } else {
        calendario.focus();
        calendario.click();
    }
}

function formatarData(dataISO) {
    if (!dataISO) return '';
    const [ano, mes, dia] = dataISO.split('-');
    return `${dia}/${mes}/${ano}`;
}

// Registra no backend que a transferência sugerida foi paga.
// O id da transferência pendente é "de-para"; os valores vêm do fechamento montado.
async function marcarComoPago(grupoId, transferenciaId, botao) {
    const fechamento = appState.fechamentos[grupoId];
    if (!fechamento) return;

    const transferencia = fechamento.transferencias.find(t => t.id === transferenciaId && t.status === 'pendente');
    if (!transferencia) return;

    const { ok, dados } = await comBotaoDesabilitado(botao, () => api(`/grupos/${grupoId}/pagamentos`, {
        method: 'POST',
        body: {
            de_id: transferencia.devedorId,
            para_id: transferencia.credorId,
            valor_centavos: transferencia.valorCentavos
        }
    }));

    if (!ok) {
        alert(mensagemDeErro(dados, 'Não foi possível registrar o pagamento.'));
    }

    await carregarEstadoGrupo(grupoId);
    atualizarTelaDoGrupo(grupoId);
}

// Apaga o pagamento; a dívida volta a aparecer como pendente.
async function desfazerPagamento(grupoId, pagamentoId) {
    if (!confirm('Desfazer este pagamento? A dívida volta a ficar pendente.')) return;

    const { ok, dados } = await api(`/grupos/${grupoId}/pagamentos/${pagamentoId}`, { method: 'DELETE' });

    if (!ok) {
        alert(mensagemDeErro(dados, 'Não foi possível desfazer o pagamento.'));
    }

    await carregarEstadoGrupo(grupoId);
    atualizarTelaDoGrupo(grupoId);
}

async function encerrarGrupo(grupoId) {
    const grupo = appState.grupos.find(g => g.id === grupoId);
    if (!grupo) return;

    if (!confirm(`Encerrar o grupo "${grupo.nome}"? Depois disso ele fica somente para consulta.`)) return;

    const { ok, dados } = await api(`/grupos/${grupoId}/encerrar`, { method: 'POST' });

    if (!ok) {
        alert(mensagemDeErro(dados, 'Não foi possível encerrar o grupo.'));
        return;
    }

    salvarGrupoNoEstado(normalizarGrupo(dados.grupo));
    appState.historico = null;
    atualizarTelaDoGrupo(grupoId);
}

function copiarChaveDoCredor(grupoId, transferenciaId, botao) {
    const fechamento = appState.fechamentos[grupoId];
    const transferencia = fechamento && fechamento.transferencias.find(t => t.id === transferenciaId);
    if (transferencia) copiarChavePix(transferencia.chavePixCredor, botao);
}

async function obterPix(grupoId, transferenciaId) {
    const fechamento = appState.fechamentos[grupoId];
    const t = fechamento && fechamento.transferencias.find(x => x.id === transferenciaId && x.status === 'pendente');
    if (!t) return null;

    const chave = `${grupoId}:${t.credorId}:${t.valorCentavos}`;
    if (!appState.pix[chave]) {
        appState.pix[chave] = api(`/grupos/${grupoId}/pix?para_id=${t.credorId}&valor_centavos=${t.valorCentavos}`)
            .then(({ ok, dados }) => {
                if (!ok) delete appState.pix[chave];
                return ok ? dados : null;
            });
    }
    return appState.pix[chave];
}

function carregarQrCodesPix() {
    const grupoId = appState.grupoAtivoId;
    document.querySelectorAll('[data-qr-pix]').forEach(async elemento => {
        const pix = await obterPix(grupoId, elemento.dataset.qrPix);
        if (!elemento.isConnected) return;
        elemento.innerHTML = pix ? pix.svg : '<span class="qr-legenda">Não foi possível gerar o QR Code</span>';
    });
}

async function copiarPixCopiaECola(grupoId, transferenciaId, botao) {
    const pix = await obterPix(grupoId, transferenciaId);
    if (pix) copiarChavePix(pix.copia_e_cola, botao);
}

function copiarChavePix(chave, botao) {
    // Tenta usar a API moderna de clipboard
    if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(chave).then(() => {
            exibirFeedbackCopiar(botao);
        }).catch(() => {
            // Fallback para navegadores mais antigos
            copiarChaveFallback(chave, botao);
        });
    } else {
        copiarChaveFallback(chave, botao);
    }
}

function copiarChaveFallback(chave, botao) {
    const textarea = document.createElement('textarea');
    textarea.value = chave;
    textarea.style.position = 'fixed';
    textarea.style.opacity = '0';
    document.body.appendChild(textarea);
    textarea.select();
    try {
        document.execCommand('copy');
        exibirFeedbackCopiar(botao);
    } catch (e) {
        alert('Não foi possível copiar. Chave: ' + chave);
    }
    document.body.removeChild(textarea);
}

function exibirFeedbackCopiar(botao) {
    const textoOriginal = botao.textContent;
    botao.textContent = '✓ Copiado!';
    botao.style.background = '#E0F2F1';
    botao.style.color = 'var(--cor-primaria)';
    botao.style.borderColor = 'var(--cor-primaria)';

    setTimeout(() => {
        botao.textContent = textoOriginal;
        botao.style.background = '';
        botao.style.color = '';
        botao.style.borderColor = '';
    }, 2000);
}

async function criarGrupo(event) {
    event.preventDefault();

    const inputNome = document.getElementById('nome-novo-grupo');
    const inputDescricao = document.getElementById('descricao-novo-grupo');
    if (!inputNome) return;

    const nome = inputNome.value.trim();
    const descricao = inputDescricao ? inputDescricao.value.trim() : '';

    if (!nome) {
        alert('Informe o nome do grupo.');
        return;
    }

    const botao = event.target.querySelector('button[type="submit"]');
    const { ok, dados } = await comBotaoDesabilitado(botao, () =>
        api('/grupos', { method: 'POST', body: { nome, descricao } }));

    if (!ok) {
        alert(mensagemDeErro(dados, 'Não foi possível criar o grupo.'));
        return;
    }

    const grupo = normalizarGrupo(dados.grupo);
    salvarGrupoNoEstado(grupo);
    window.location.hash = `#grupo/${grupo.id}`;
}

async function entrarComCodigo(event) {
    event.preventDefault();

    const inputCodigo = document.getElementById('codigo-convite-input');
    const containerFeedback = document.getElementById('feedback-entrar-codigo');
    if (!inputCodigo) return;

    const codigo = inputCodigo.value.trim().toUpperCase();

    function exibirFeedback(mensagem, sucesso) {
        if (!containerFeedback) {
            alert(mensagem);
            return;
        }
        containerFeedback.style.display = 'block';
        containerFeedback.style.background = sucesso ? '#E0F2F1' : '#FFEBEE';
        containerFeedback.style.color = sucesso ? '#0B6E61' : '#C62828';
        containerFeedback.style.border = `1px solid ${sucesso ? '#B2DFDB' : '#FFCDD2'}`;
        containerFeedback.textContent = mensagem;
    }

    if (!codigo || codigo.length < 4) {
        exibirFeedback('Código inválido. Digite ao menos 4 caracteres.', false);
        return;
    }

    const { ok, dados } = await api('/grupos/entrar', { method: 'POST', body: { codigo } });

    if (!ok) {
        exibirFeedback(mensagemDeErro(dados, 'Não foi possível entrar no grupo.'), false);
        return;
    }

    const grupo = normalizarGrupo(dados.grupo);
    salvarGrupoNoEstado(grupo);

    exibirFeedback(`✓ Você entrou no grupo "${grupo.nome}". Redirecionando...`, true);
    setTimeout(() => {
        window.location.hash = `#grupo/${grupo.id}`;
    }, 800);
}

function copiarConvite(grupoId, botao) {
    const grupo = appState.grupos.find(g => g.id === grupoId);
    if (!grupo) return;

    copiarChavePix(`${window.location.origin}/app.html#convite/${grupo.codigoConvite}`, botao);
}

async function salvarPerfil(event) {
    event.preventDefault();

    const inputNome = document.getElementById('perfil-nome');
    const inputEmail = document.getElementById('perfil-email');
    const inputTelefone = document.getElementById('perfil-telefone');
    const inputPix = document.getElementById('perfil-pix');
    const feedback = document.getElementById('feedback-salvar-perfil');

    if (!inputNome || !inputEmail || !inputPix) return;

    const { ok, dados } = await api('/me', {
        method: 'PUT',
        body: {
            nome: inputNome.value.trim(),
            email: inputEmail.value.trim(),
            telefone: inputTelefone ? inputTelefone.value.trim() : '',
            chave_pix: inputPix.value.trim()
        }
    });

    if (!ok) {
        alert(mensagemDeErro(dados, 'Não foi possível salvar o perfil.'));
        return;
    }

    // Atualiza o appState e o nome/avatar da barra lateral
    definirUsuarioLogado(dados.user);

    if (feedback) {
        feedback.style.display = 'inline';
        setTimeout(() => {
            feedback.style.display = 'none';
        }, 2000);
    }
}

async function comBotaoDesabilitado(botao, requisicao) {
    if (botao) botao.disabled = true;
    try {
        return await requisicao();
    } catch (e) {
        return { ok: false, dados: { error: 'Não foi possível conectar ao servidor.' } };
    } finally {
        if (botao) botao.disabled = false;
    }
}
