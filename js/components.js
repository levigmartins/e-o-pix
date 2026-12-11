function renderViewGrupos() {
    const grupos = appState.grupos.filter(g => g.status !== 'encerrado');
    
    const cardsHTML = grupos.length === 0
        ? '<p class="texto-suave">Você ainda não participa de nenhum grupo. Crie um novo ou entre com um código de convite.</p>'
        : grupos.map(g => {
        let textoSaldo;
        if (g.saldoUsuario > 0) {
            textoSaldo = `Você recebe<br><strong class="positivo">${formatarMoeda(g.saldoUsuario)}</strong>`;
        } else if (g.saldoUsuario < 0) {
            textoSaldo = `Você deve<br><strong class="negativo">${formatarMoeda(Math.abs(g.saldoUsuario))}</strong>`;
        } else {
            textoSaldo = `Sem pendências<br><strong>${formatarMoeda(0)}</strong>`;
        }

        return `
            <a href="#grupo/${g.id}" class="card-grupo" aria-label="Grupo ${escaparHtml(g.nome)}">
                <div class="card-grupo-header">
                    <div class="avatar-grupo" style="background:${g.corFundo}; color:${g.corTexto};" aria-hidden="true">${g.iniciais}</div>
                    <div class="card-grupo-info">
                        <h4>${escaparHtml(g.nome)}</h4>
                        <span>${g.membros.length} participantes</span>
                    </div>
                </div>
                <div class="card-grupo-saldo">
                    ${textoSaldo}
                </div>
            </a>
        `;
    }).join('');

    return `
        <section id="view-grupos" class="view-section">
            <h3>Grupos ativos (${grupos.length})</h3>
            <div class="grid-cards">
                ${cardsHTML}
            </div>

            <h3 style="margin-top: 32px;">Novo grupo</h3>
            <div class="grid-forms">
                <form id="form-criar-grupo" class="card-form" onsubmit="criarGrupo(event)">
                    <h4>Criar um grupo</h4>
                    <label for="nome-novo-grupo">Nome do grupo</label>
                    <input type="text" id="nome-novo-grupo" placeholder="Ex.: Viagem de fim de ano" required maxlength="80">
                    <label for="descricao-novo-grupo">Descrição (opcional)</label>
                    <textarea id="descricao-novo-grupo" placeholder="Para que é esse grupo?" maxlength="500"></textarea>
                    <button type="submit" class="btn-primary" style="margin-top:16px; width: fit-content;">Criar grupo</button>
                </form>
                <form id="form-entrar-grupo" class="card-form" onsubmit="entrarComCodigo(event)">
                    <h4>Entrar com código</h4>
                    <p class="texto-suave">Peça o código de convite para quem criou o grupo.</p>
                    <label for="codigo-convite-input">Código de convite</label>
                    <input type="text" id="codigo-convite-input" placeholder="Ex.: K7P2QX" required maxlength="10">
                    <button type="submit" class="btn-outline" style="margin-top:16px; width: fit-content;">Entrar no grupo</button>
                    <div id="feedback-entrar-codigo" style="display: none; margin-top: 12px; font-size: 0.85rem; padding: 8px 12px; border-radius: 6px;"></div>
                </form>
            </div>
        </section>
    `;
}

/**
 * Gera o HTML da visão "Detalhes do Grupo" (#grupo/:id)
 */
function renderViewGrupoAtivo(grupoId) {
    const grupo = appState.grupos.find(g => g.id === grupoId);
    if (!grupo) return '<p>Grupo não encontrado.</p>';

    const despesas = appState.despesas[grupoId] || [];
    const encerrado = grupo.status === 'encerrado';

    const infoGrupo = encerrado
        ? `${grupo.membros.length} membros · encerrado em <strong>${formatarDataCompleta(grupo.encerradoEm)}</strong> · somente leitura`
        : `${grupo.membros.length} membros · código de convite <strong>${grupo.codigoConvite}</strong>`;

    const listaDespesasHTML = despesas.map(d => {
        const tagsParticipantes = d.participantes.map(p => 
            `<span class="tag-participante ${p === 'Você' ? 'ativo' : ''}">${escaparHtml(p)}</span>`
        ).join('');

        const badgeNaoEnvolvido = d.naoEnvolvido 
            ? `<span class="badge-nao-envolvido">não envolvido</span>` 
            : '';

        return `
            <div class="card-despesa ${d.naoEnvolvido ? 'despesa-nao-envolvido' : ''}">
                <div class="despesa-data">
                    <strong>${d.data.split(' ')[0]}</strong>
                    <span>${d.data.split(' ')[1]}</span>
                </div>
                <div class="despesa-info">
                    <h4>${escaparHtml(d.descricao)}</h4>
                    <span class="despesa-meta">${escaparHtml(d.categoria)} · pago por <strong>${escaparHtml(d.pagoPor)}</strong>${d.tipoDivisao === 'personalizada' ? ' · valores por pessoa' : ''}</span>
                    <div class="despesa-participantes">${tagsParticipantes}</div>
                </div>
                <div class="despesa-valor">
                    <strong>${formatarMoeda(d.valorTotal)}</strong>
                    ${badgeNaoEnvolvido}
                    ${encerrado ? '' : `<button type="button" class="link-excluir-despesa" onclick="excluirDespesa('${grupoId}', ${d.id})" aria-label="Excluir ${escaparHtml(d.descricao)}">Excluir</button>`}
                </div>
            </div>
        `;
    }).join('');

    return `
        <section id="view-grupo" class="view-section">
            <div class="grupo-header">
                <div class="avatar-grupo" style="background:${grupo.corFundo}; color:${grupo.corTexto}; width:48px; height:48px; font-size:1.2rem;">${grupo.iniciais}</div>
                <div>
                    <h2>${escaparHtml(grupo.nome)}</h2>
                    <span class="texto-suave">${infoGrupo}</span>
                </div>
            </div>

            <div class="despesas-header">
                <h3>Despesas</h3>
                <span class="texto-suave">${despesas.length} despesas · total ${formatarMoeda(despesas.reduce((acc, d) => acc + d.valorTotal, 0))}</span>
            </div>

            <div class="lista-despesas">
                ${listaDespesasHTML || '<p class="texto-suave">Nenhuma despesa registrada ainda.</p>'}
            </div>
        </section>
    `;
}
/**
 * Gera o HTML da visão "Fechamento" completa.
 * Inclui demonstrativo, tabela de saldos, transferências e módulo Pix.
 */
function renderViewFechamento(grupoId) {
    const grupo = appState.grupos.find(g => g.id === grupoId);
    
    if (!grupo) {
        return `
            <section id="view-fechamento" class="view-section">
                <div class="card-tabela" style="text-align: center; padding: 48px 24px;">
                    <h3>Grupo não encontrado</h3>
                    <p class="texto-suave" style="margin: 8px 0 24px;">O grupo solicitado não existe ou foi removido.</p>
                    <button class="btn-primary" onclick="window.location.hash='#grupos'">Ver meus grupos</button>
                </div>
            </section>
        `;
    }

    const encerrado = grupo.status === 'encerrado';
    const souCriador = grupo.criadoPorId === appState.usuarioLogado.id;

    // Os saldos chegam do backend; antes disso ainda não dá para saber se há fechamento.
    if (!appState.saldos[grupoId]) {
        return `
            <section id="view-fechamento" class="view-section">
                <div class="card-tabela" style="text-align: center; padding: 48px 24px;">
                    <p class="texto-suave">Carregando fechamento...</p>
                </div>
            </section>
        `;
    }

    const fechamento = appState.fechamentos[grupoId];

    if (!fechamento) {
        return `
            <section id="view-fechamento" class="view-section">
                <div class="card-tabela" style="text-align: center; padding: 48px 24px;">
                    <div style="font-size: 2.5rem; margin-bottom: 16px;">📊</div>
                    <h3>Nenhum fechamento pendente</h3>
                    <p class="texto-suave" style="max-width: 440px; margin: 8px auto 24px;">
                        O grupo <strong>${escaparHtml(grupo.nome)}</strong> ainda não possui despesas ou transferências para quitar.
                    </p>
                    <div style="display: flex; gap: 12px; justify-content: center; flex-wrap: wrap;">
                        <button class="btn-outline" onclick="window.location.hash='#grupo/${grupo.id}'">Voltar ao grupo</button>
                        ${encerrado ? '' : `<button class="btn-primary" onclick="window.location.hash='#grupo/${grupo.id}/nova-despesa'">+ Adicionar despesa</button>`}
                    </div>
                </div>
            </section>
        `;
    }

    // ===== 1. Calcular status geral =====
    const totalTransferencias = fechamento.transferencias.length;
    const transferenciasPagas = fechamento.transferencias.filter(t => t.status === 'pago').length;
    const valorQuitado = fechamento.transferencias
        .filter(t => t.status === 'pago')
        .reduce((acc, t) => acc + t.valor, 0);
    const valorTotal = fechamento.transferencias.reduce((acc, t) => acc + t.valor, 0);
    const percentualQuitado = valorTotal > 0 ? (valorQuitado / valorTotal) * 100 : 0;

    // ===== 2. Gerar linhas da tabela de saldos =====
    const linhasSaldos = fechamento.membros.map(m => {
        const classeSaldo = m.saldo >= 0 ? 'positivo' : 'negativo';
        const sinal = m.saldo >= 0 ? '+' : '-';
        const nomeExibicao = m.isVoce ? `${escaparHtml(m.nome)} (você)` : escaparHtml(m.nome);
        const classeLinha = m.isVoce ? 'linha-destaque' : '';

        return `
            <tr class="${classeLinha}">
                <td>${nomeExibicao}</td>
                <td>${formatarMoeda(m.pagou)}</td>
                <td>${formatarMoeda(m.consumiu)}</td>
                <td class="${classeSaldo}">${sinal} ${formatarMoeda(Math.abs(m.saldo))}</td>
            </tr>
        `;
    }).join('');

    // ===== 3. Gerar lista de transferências =====
    const listaTransferencias = fechamento.transferencias.map(t => {
        return renderTransferencia(t, grupoId);
    }).join('');

    // ===== 4. Encerrar grupo =====
    // Só quem criou o grupo encerra, e só depois que todas as dívidas foram quitadas.
    const podeEncerrar = transferenciasPagas === totalTransferencias;
    let blocoEncerrar;

    if (encerrado) {
        blocoEncerrar = `
            <p class="texto-suave" style="font-size: 0.85rem;">
                Grupo encerrado em <strong>${formatarDataCompleta(grupo.encerradoEm)}</strong>. Este extrato é somente leitura.
            </p>`;
    } else if (!souCriador) {
        blocoEncerrar = `
            <p class="texto-suave" style="font-size: 0.85rem;">
                Só quem criou o grupo pode encerrá-lo${podeEncerrar ? '.' : ', depois que todos os pagamentos forem confirmados.'}
            </p>`;
    } else if (podeEncerrar) {
        blocoEncerrar = `
            <button class="btn-primary" onclick="encerrarGrupo('${grupo.id}')">Encerrar grupo</button>
            <p class="texto-suave" style="font-size: 0.85rem; margin-top: 8px;">
                Todos os pagamentos foram confirmados. Você pode encerrar o grupo.
            </p>`;
    } else {
        blocoEncerrar = `
            <button class="btn-primary" disabled
                    title="Disponível quando todos os pagamentos forem confirmados"
                    style="opacity: 0.4; cursor: not-allowed;">
                Encerrar grupo
            </button>
            <p class="texto-suave" style="font-size: 0.85rem; margin-top: 8px;">
                Disponível quando todos os pagamentos forem confirmados.
            </p>`;
    }

    let textoStatus;
    if (encerrado) {
        textoStatus = 'Grupo encerrado';
    } else if (podeEncerrar) {
        textoStatus = '✓ Todos os pagamentos confirmados';
    } else {
        textoStatus = `Em acerto · ${transferenciasPagas} de ${totalTransferencias} pagamentos`;
    }

    return `
        <section id="view-fechamento" class="view-section">
            
            <!-- Header com status de acerto -->
            <div class="fechamento-header">
                <div>
                    <h2>Fechamento de conta</h2>
                    <div class="badge-status-fechamento ${podeEncerrar ? 'concluido' : 'em-andamento'}">
                        ${textoStatus}
                    </div>
                </div>
                <div class="fechamento-progresso">
                    <div class="rs-progress-bar" style="margin-bottom: 0;">
                        <div class="rs-progress-fill" style="width: ${percentualQuitado}%;"></div>
                    </div>
                    <span class="texto-suave" style="font-size: 0.8rem; margin-top: 4px; display: block;">
                        ${formatarMoeda(valorQuitado)} de ${formatarMoeda(valorTotal)} quitado
                    </span>
                </div>
            </div>

            <!-- Resumo -->
            <div class="card-resumo">
                <h3>Resumo</h3>
                <div class="grid-resumo">
                    <div class="resumo-item">
                        <span>Total gasto pelo grupo</span>
                        <strong>${formatarMoeda(fechamento.totalGasto)}</strong>
                    </div>
                    <div class="resumo-item">
                        <span>Custo médio por pessoa</span>
                        <strong>${formatarMoeda(fechamento.custoMedio)}</strong>
                    </div>
                    <div class="resumo-item">
                        <span>Despesas registradas</span>
                        <strong>${fechamento.qtdDespesas}</strong>
                    </div>
                </div>
            </div>

            <!-- Tabela de Saldos -->
            <div class="card-tabela">
                <h3>Saldo de cada membro</h3>
                <div class="tabela-wrapper">
                    <table class="tabela-saldos">
                        <thead>
                            <tr>
                                <th>Membro</th>
                                <th>Pagou</th>
                                <th>Consumiu</th>
                                <th>Saldo</th>
                            </tr>
                        </thead>
                        <tbody>
                            ${linhasSaldos}
                            <tr class="linha-total">
                                <td>Total</td>
                                <td>${formatarMoeda(fechamento.totalGasto)}</td>
                                <td>${formatarMoeda(fechamento.totalGasto)}</td>
                                <td>R$ 0,00</td>
                            </tr>
                        </tbody>
                    </table>
                </div>
            </div>

            <!-- Transferências para quitar -->
            <div class="card-transferencias">
                <h3>Transferências para quitar</h3>
                <p class="texto-suave" style="margin-bottom: 20px;">
                    O menor número de Pix para todo mundo ficar zerado
                </p>
                <div class="lista-transferencias">
                    ${listaTransferencias || '<p class="texto-suave">Ninguém deve nada para ninguém neste grupo.</p>'}
                </div>
            </div>

            <!-- Botão Encerrar Grupo -->
            <div class="card-encerrar-grupo">
                ${blocoEncerrar}
            </div>

        </section>
    `;
}


// gera o HTML de um item de transferência, pago ou pendente, quando o usario é devedor exibe o modulo pix
 
function renderTransferencia(t, grupoId) {
    const grupo = appState.grupos.find(g => g.id === grupoId);
    const encerrado = grupo && grupo.status === 'encerrado';
    const isPago = t.status === 'pago';
    const usuarioLogado = appState.usuarioLogado;
    const isDevedor = t.devedorId === usuarioLogado.id;
    const isCredor = t.credorId === usuarioLogado.id;
    const nomeCredor = escaparHtml(t.credorNome);
    const textoDevedor = isDevedor ? 'Você' : escaparHtml(t.devedorNome);
    const textoCredor = isCredor ? 'você' : nomeCredor;

    // Status badge
    const badge = isPago
        ? `<span class="badge-pago">Pago em ${t.dataPagamento}</span>`
        : `<span class="badge-pendente">Pendente</span>`;

    // Só quem recebe confirma (ou desfaz) o pagamento.
    let acao = '';
    if (isPago) {
        if (isCredor && !encerrado) {
            acao = `<button class="btn-outline-sm" onclick="desfazerPagamento('${grupoId}', '${t.id}')">Desfazer</button>`;
        }
    } else if (isCredor) {
        acao = `<button class="btn-primary" style="width: fit-content; padding: 8px 16px; font-size: 0.85rem;" 
                   onclick="marcarComoPago('${grupoId}', '${t.id}', this)">
               Marcar como pago
           </button>`;
    } else {
        acao = `<span class="texto-suave" style="font-size: 0.8rem;">${nomeCredor} confirma o recebimento</span>`;
    }

    // Só aparece para o devedor em transferencias pendentes
    const moduloPix = (!isPago && isDevedor) ? `
        <div class="pix-box">
            <div class="qr-code-container">
                <div class="qr-code-placeholder">
                    <!-- QR Code simulado via SVG -->
                    <svg viewBox="0 0 100 100" xmlns="http://www.w3.org/2000/svg">
                        <rect width="100" height="100" fill="white"/>
                        <!-- Padrões de posição (cantos) -->
                        <rect x="5" y="5" width="20" height="20" fill="black"/>
                        <rect x="8" y="8" width="14" height="14" fill="white"/>
                        <rect x="11" y="11" width="8" height="8" fill="black"/>
                        
                        <rect x="75" y="5" width="20" height="20" fill="black"/>
                        <rect x="78" y="8" width="14" height="14" fill="white"/>
                        <rect x="81" y="11" width="8" height="8" fill="black"/>
                        
                        <rect x="5" y="75" width="20" height="20" fill="black"/>
                        <rect x="8" y="78" width="14" height="14" fill="white"/>
                        <rect x="11" y="81" width="8" height="8" fill="black"/>
                        
                        <!-- Dados simulados -->
                        <rect x="30" y="10" width="5" height="5" fill="black"/>
                        <rect x="40" y="15" width="5" height="5" fill="black"/>
                        <rect x="50" y="10" width="5" height="5" fill="black"/>
                        <rect x="30" y="25" width="5" height="5" fill="black"/>
                        <rect x="45" y="30" width="5" height="5" fill="black"/>
                        <rect x="60" y="20" width="5" height="5" fill="black"/>
                        <rect x="10" y="40" width="5" height="5" fill="black"/>
                        <rect x="20" y="50" width="5" height="5" fill="black"/>
                        <rect x="30" y="45" width="5" height="5" fill="black"/>
                        <rect x="40" y="55" width="5" height="5" fill="black"/>
                        <rect x="55" y="40" width="5" height="5" fill="black"/>
                        <rect x="65" y="50" width="5" height="5" fill="black"/>
                        <rect x="75" y="45" width="5" height="5" fill="black"/>
                        <rect x="85" y="55" width="5" height="5" fill="black"/>
                        <rect x="35" y="70" width="5" height="5" fill="black"/>
                        <rect x="45" y="80" width="5" height="5" fill="black"/>
                        <rect x="55" y="75" width="5" height="5" fill="black"/>
                        <rect x="65" y="85" width="5" height="5" fill="black"/>
                        <rect x="80" y="70" width="5" height="5" fill="black"/>
                        <rect x="85" y="85" width="5" height="5" fill="black"/>
                    </svg>
                </div>
                <span class="qr-legenda">QR Code estático</span>
            </div>
            
            <div class="pix-info">
                <span class="pix-info-label">Chave Pix de ${nomeCredor} (${t.tipoChavePix})</span>
                <div class="pix-chave">
                    <input type="text" value="${escaparHtml(t.chavePixCredor)}" readonly id="pix-chave-${t.id}">
                    <button class="btn-outline-sm" onclick="copiarChavePix(document.getElementById('pix-chave-${t.id}').value, this)">
                        Copiar chave
                    </button>
                </div>
                <p class="texto-suave" style="margin-top: 8px; font-size: 0.85rem;">
                    Depois de fazer o Pix, peça para ${nomeCredor} marcar como pago.
                </p>
            </div>
        </div>
    ` : '';

    return `
        <div class="transferencia-item ${isPago ? 'paga' : ''} ${!isPago && isDevedor ? 'destaque' : ''}">
            <div class="transferencia-header">
                <span class="transferencia-texto">
                    <strong>${textoDevedor}</strong> paga 
                    <strong>${formatarMoeda(t.valor)}</strong> para 
                    <strong>${textoCredor}</strong>
                </span>
                <div class="transferencia-acoes">
                    ${badge}
                    ${acao}
                </div>
            </div>
            ${moduloPix}
        </div>
    `;
}

// Gera o HTML da visão "Perfil" (#perfil)
function renderViewPerfil() {
    const usuario = appState.usuarioLogado;
    const historico = appState.historico;

    const membroDesde = usuario.membroDesde
        ? `Membro desde ${new Date(usuario.membroDesde).toLocaleDateString('pt-BR', { month: 'long', year: 'numeric' })}`
        : '';

    let linhasEncerrados;
    if (!historico) {
        linhasEncerrados = '<tr><td colspan="5" class="texto-suave">Carregando...</td></tr>';
    } else if (historico.encerrados.length === 0) {
        linhasEncerrados = '<tr><td colspan="5" class="texto-suave">Nenhum grupo encerrado ainda.</td></tr>';
    } else {
        linhasEncerrados = historico.encerrados.map(g => `
            <tr>
                <td>${escaparHtml(g.nome)}</td>
                <td>${g.encerradoEm}</td>
                <td>${g.qtdMembros}</td>
                <td>${formatarMoeda(g.total)}</td>
                <td><a href="#grupo/${g.id}" class="link-primario">Ver extrato</a></td>
            </tr>
        `).join('');
    }

    return `
        <section id="view-perfil" class="view-section">
            <div class="perfil-header">
                <div class="avatar-grande">${escaparHtml(usuario.iniciais)}</div>
                <div>
                    <h2>Perfil</h2>
                    <span class="texto-suave">${membroDesde}</span>
                </div>
            </div>

            <div class="card-resumo">
                <h3>Sua participação</h3>
                <div class="grid-resumo">
                    <div class="resumo-item"><span>Grupos participados</span><strong>${historico ? historico.gruposParticipados : '—'}</strong></div>
                    <div class="resumo-item"><span>Despesas registradas</span><strong>${historico ? historico.despesasRegistradas : '—'}</strong></div>
                    <div class="resumo-item"><span>Total já dividido</span><strong>${historico ? formatarMoeda(historico.totalDividido) : '—'}</strong></div>
                </div>
            </div>

            <form id="form-perfil" class="card-form" onsubmit="salvarPerfil(event)">
                <h3>Dados pessoais</h3>
                <div class="grid-2-col">
                    <div>
                        <label for="perfil-nome">Nome completo</label>
                        <input type="text" id="perfil-nome" name="nome" value="${escaparHtml(usuario.nome)}" required autocomplete="name">
                    </div>
                    <div>
                        <label for="perfil-email">E-mail</label>
                        <input type="email" id="perfil-email" name="email" value="${escaparHtml(usuario.email)}" required autocomplete="email">
                    </div>
                    <div>
                        <label for="perfil-telefone">Telefone</label>
                        <input type="tel" id="perfil-telefone" name="telefone" value="${escaparHtml(usuario.telefone)}" placeholder="(31) 99999-0000" autocomplete="tel">
                    </div>
                    <div>
                        <label for="perfil-pix">Chave Pix</label>
                        <input type="text" id="perfil-pix" name="chavePix" value="${escaparHtml(usuario.chavePix)}" required>
                    </div>
                </div>
                <div style="display: flex; align-items: center; gap: 12px; margin-top: 16px;">
                    <button type="submit" class="btn-primary" style="width:fit-content;">Salvar alterações</button>
                    <span id="feedback-salvar-perfil" style="display: none; font-size: 0.85rem; color: var(--cor-primaria); font-weight: 500;">✓ Alterações salvas!</span>
                </div>
            </form>

            <div class="card-tabela">
                <h3>Grupos arquivados</h3>
                <p class="texto-suave">Grupos já encerrados. Abra para ver o extrato completo.</p>
                <div class="tabela-wrapper">
                    <table class="tabela-saldos">
                        <thead>
                            <tr><th>Grupo</th><th>Encerrado em</th><th>Membros</th><th>Total</th><th></th></tr>
                        </thead>
                        <tbody>
                            ${linhasEncerrados}
                        </tbody>
                    </table>
                </div>
            </div>
        </section>
    `;
}

// funcoes da right-sidebar

function renderRightSidebarGrupos() {
    const ativos = appState.grupos.filter(g => g.status !== 'encerrado');
    const deve = ativos.filter(g => g.saldoUsuario < 0).reduce((acc, g) => acc + Math.abs(g.saldoUsuario), 0);
    const recebe = ativos.filter(g => g.saldoUsuario > 0).reduce((acc, g) => acc + g.saldoUsuario, 0);
    const saldo = recebe - deve;
    const classeSaldo = saldo >= 0 ? 'positivo' : 'negativo';

    const pendencias = ativos.filter(g => g.saldoUsuario !== 0).map(g => `
            <div class="rs-card-pendencia">
                <div class="rs-pendencia-header"><span class="rs-pendencia-nome">${g.saldoUsuario < 0 ? 'Pagar' : 'Receber'}</span></div>
                <div class="rs-pendencia-detalhe">${escaparHtml(g.nome)} · <span class="${g.saldoUsuario < 0 ? 'negativo' : 'positivo'}">${formatarMoeda(Math.abs(g.saldoUsuario))}</span></div>
            </div>
        `).join('');

    return `
        <div class="rs-section">
            <h3 class="rs-title">Resumo geral</h3>
            <div class="rs-row"><span class="rs-label">Você deve</span><span class="rs-value negativo">${formatarMoeda(deve)}</span></div>
            <div class="rs-row"><span class="rs-label">Você recebe</span><span class="rs-value positivo">${formatarMoeda(recebe)}</span></div>
            <div class="rs-divider"></div>
            <div class="rs-row destaque"><span class="rs-label">Saldo total</span><span class="rs-value ${classeSaldo}">${saldo < 0 ? '- ' : ''}${formatarMoeda(Math.abs(saldo))}</span></div>
            <div class="rs-divider"></div>
            <h3 class="rs-title" style="margin-top: 24px;">Pendências</h3>
            ${pendencias || '<p class="texto-suave">Nenhuma pendência.</p>'}
        </div>
    `;
}

function renderRightSidebarGrupoAtivo(grupoId) {
    const grupo = appState.grupos.find(g => g.id === grupoId);
    if (!grupo) return '';

    const membrosHTML = grupo.membros.map(m => {
        const saldo = m.saldo || 0;
        const classeSaldo = saldo >= 0 ? 'positivo' : 'negativo';
        const sinal = saldo >= 0 ? '+' : '-';
        const isVoce = m.id === appState.usuarioLogado.id;

        return `
            <div class="rs-membro-row ${isVoce ? 'ativo' : ''}">
                <div class="rs-membro-info">
                    <div class="avatar-sm" style="background:${m.corFundo || '#eee'}; color:${m.corTexto || '#333'};">${m.iniciais}</div>
                    <span>${isVoce ? 'Você' : escaparHtml(m.nome)}</span>
                </div>
                <span class="rs-value ${classeSaldo}">${sinal} ${formatarMoeda(Math.abs(saldo))}</span>
            </div>
        `;
    }).join('');

    const totalGasto = (appState.despesas[grupoId] || []).reduce((acc, d) => acc + d.valorTotal, 0);

    return `
        <div class="rs-section">
            <h3 class="rs-title">Saldos do grupo</h3>
            <p class="rs-subtitle">Quanto cada um pagou menos o que consumiu</p>
            ${membrosHTML}
            <div class="rs-divider"></div>
            <div class="rs-row destaque"><span class="rs-label">Total gasto</span><span class="rs-value">${formatarMoeda(totalGasto)}</span></div>
            <button class="rs-btn-outline" style="margin-top: 24px;" onclick="window.location.hash='#fechamento/${grupoId}'">Ver fechamento</button>
        </div>
    `;
}

function renderRightSidebarFechamento(grupoId) {
    const fechamento = appState.grupos.some(g => g.id === grupoId) ? appState.fechamentos[grupoId] : null;
    if (!fechamento) {
        return `
            <div class="rs-section">
                <h3 class="rs-title">Acerto de contas</h3>
                <p class="rs-subtitle">Nenhuma pendência ou transferência calculada para este grupo.</p>
            </div>
        `;
    }

    const total = fechamento.transferencias.length;
    const pagas = fechamento.transferencias.filter(t => t.status === 'pago').length;
    const valorQuitado = fechamento.transferencias
        .filter(t => t.status === 'pago')
        .reduce((acc, t) => acc + t.valor, 0);
    const valorTotal = fechamento.transferencias.reduce((acc, t) => acc + t.valor, 0);
    const percentual = valorTotal > 0 ? (valorQuitado / valorTotal) * 100 : 0;

    const transferenciasHTML = fechamento.transferencias.map(t => {
        const isPago = t.status === 'pago';
        const textoDevedor = t.devedorId === appState.usuarioLogado.id ? 'Você' : escaparHtml(t.devedorNome);
        const textoCredor = t.credorId === appState.usuarioLogado.id ? 'você' : escaparHtml(t.credorNome);
        const badge = isPago
            ? `<span class="badge-pago">Pago</span>`
            : `<span class="badge-pendente">Pendente</span>`;

        return `
            <div class="rs-card-pendencia">
                <div class="rs-pendencia-header">
                    <span class="rs-pendencia-nome">${textoDevedor} → ${textoCredor}</span>
                    ${badge}
                </div>
            </div>
        `;
    }).join('');

    return `
        <div class="rs-section">
            <h3 class="rs-title">Acerto de contas</h3>
            <p class="rs-subtitle">
                Quitado <strong>${formatarMoeda(valorQuitado)}</strong> de ${formatarMoeda(valorTotal)}
            </p>
            
            <div class="rs-progress-bar">
                <div class="rs-progress-fill" style="width: ${percentual}%;"></div>
            </div>
            <p class="rs-subtitle" style="margin-top: -16px; margin-bottom: 24px; font-size: 0.8rem;">
                ${pagas} de ${total} pagamentos confirmados
            </p>
            
            ${transferenciasHTML}
            
            <button class="rs-btn-outline" style="margin-top: 24px;" 
                    onclick="window.location.hash='#grupo/${grupoId}'">
                Voltar ao grupo
            </button>
        </div>
    `;
}

function renderRightSidebarPerfil() {
    const ativos = appState.grupos.filter(g => g.status !== 'encerrado');
    const deve = ativos.filter(g => g.saldoUsuario < 0).reduce((acc, g) => acc + Math.abs(g.saldoUsuario), 0);
    const recebe = ativos.filter(g => g.saldoUsuario > 0).reduce((acc, g) => acc + g.saldoUsuario, 0);
    const saldo = recebe - deve;
    const classeSaldo = saldo >= 0 ? 'positivo' : 'negativo';

    return `
        <div class="rs-section">
            <h3 class="rs-title">Resumo geral</h3>
            <div class="rs-row"><span class="rs-label">Você deve</span><span class="rs-value negativo">${formatarMoeda(deve)}</span></div>
            <div class="rs-row"><span class="rs-label">Você recebe</span><span class="rs-value positivo">${formatarMoeda(recebe)}</span></div>
            <div class="rs-divider"></div>
            <div class="rs-row destaque"><span class="rs-label">Saldo total</span><span class="rs-value ${classeSaldo}">${saldo < 0 ? '- ' : ''}${formatarMoeda(Math.abs(saldo))}</span></div>
            <p class="rs-subtitle" style="margin-top: 16px;">${ativos.length} ${ativos.length === 1 ? 'grupo ativo' : 'grupos ativos'}</p>
            <button class="rs-btn-outline" style="margin-top: 24px;" onclick="window.location.hash='#grupos'">Ver meus grupos</button>
        </div>
    `;
}

//Nova Despesa
function renderViewNovaDespesa(grupoId) {
    const grupo = appState.grupos.find(g => g.id === grupoId);
    if (!grupo) return '<p>Grupo não encontrado.</p>';
    if (grupo.status === 'encerrado') {
        return '<p class="texto-suave">Este grupo já foi encerrado e não aceita novas despesas.</p>';
    }

    const usuarioLogado = appState.usuarioLogado;

    const botoesParticipantes = grupo.membros.map(m => {
        const isVoce = m.id === usuarioLogado.id;
        const nomeExibicao = isVoce ? 'Você' : escaparHtml(m.nome);
        const avatarStyle = isVoce 
            ? `background: #E0F2F1; color: var(--cor-primaria);` 
            : `background: ${m.corFundo || '#eee'}; color: ${m.corTexto || '#333'};`;

        return `
            <button type="button" 
                    class="btn-participante ${isVoce ? 'selecionado' : ''}" 
                    data-membro-id="${m.id}"
                    onclick="toggleParticipante(this)">
                <div class="avatar-participante" style="${avatarStyle}">${m.iniciais}</div>
                <span>${nomeExibicao}</span>
            </button>
        `;
    }).join('');

    const opcoesPagador = grupo.membros.map(m => {
        const isVoce = m.id === usuarioLogado.id;
        const nomeExibicao = isVoce ? 'Você' : escaparHtml(m.nome);
        return `<option value="${m.id}" ${isVoce ? 'selected' : ''}>${nomeExibicao}</option>`;
    }).join('');

    return `
        <section id="view-nova-despesa" class="view-section">
            <div class="card-nova-despesa">
                <h2>Nova despesa</h2>
                <p class="texto-suave" style="margin-bottom: 24px;">
                    Marque só quem consumiu esse item. O valor é dividido entre essas pessoas.
                </p>

                <form id="form-nova-despesa" onsubmit="salvarDespesa(event, '${grupoId}')">
                    <!-- Descrição -->
                    <div class="form-group">
                        <label for="descricao">Descrição</label>
                        <input type="text" id="descricao" name="descricao" 
                               placeholder="Pizza de sábado" required maxlength="120">
                    </div>

                    <!-- Linha: Valor, Data, Categoria -->
                    <div class="form-row-3">
                        <div class="form-group">
                            <label for="valor">Valor (R$)</label>
                            <input type="number" id="valor" name="valor" 
                                   step="0.01" min="0.01" 
                                   placeholder="90.00" 
                                   oninput="atualizarDivisao('${grupoId}')" required>
                        </div>
                        <div class="form-group">
                            <label for="data">Data</label>
                            <input type="date" id="data" name="data" required>
                        </div>
                        <div class="form-group">
                            <label for="categoria">Categoria</label>
                            <select id="categoria" name="categoria">
                                <option value="Alimentação">Alimentação</option>
                                <option value="Transporte">Transporte</option>
                                <option value="Hospedagem">Hospedagem</option>
                                <option value="Bebidas">Bebidas</option>
                                <option value="Lazer">Lazer</option>
                                <option value="Outros">Outros</option>
                            </select>
                        </div>
                    </div>

                    <!-- Quem pagou -->
                    <div class="form-group">
                        <label for="pagador">Quem pagou?</label>
                        <select id="pagador" name="pagador" required>
                            ${opcoesPagador}
                        </select>
                    </div>

                    <!-- Quem participou -->
                    <div class="form-group">
                        <label>Quem participou?</label>
                        <div class="grid-participantes" id="grid-participantes">
                            ${botoesParticipantes}
                        </div>
                        <button type="button" class="link-marcar-todos" 
                                onclick="toggleTodosParticipantes('${grupoId}')">
                            Marcar todos
                        </button>
                    </div>

                    <div class="form-group">
                        <label class="opcao-divisao">
                            <input type="checkbox" id="divisao-personalizada" onchange="atualizarDivisao('${grupoId}')">
                            Valores diferentes por pessoa
                        </label>
                        <div class="grid-cotas" id="cotas-personalizadas" hidden></div>
                    </div>

                    <!-- Resumo da divisão (atualizado em tempo real) -->
                    <div class="resumo-divisao" id="resumo-divisao">
                        <span id="texto-divisao">R$ 0,00 dividido entre 1 pessoa</span>
                        <strong id="valor-por-pessoa">R$ 0,00 cada</strong>
                    </div>

                    <!-- Ações -->
                    <div class="form-actions">
                        <button type="button" class="btn-outline" 
                                onclick="window.location.hash='#grupo/${grupoId}'">
                            Cancelar
                        </button>
                        <button type="submit" class="btn-primary">
                            Salvar despesa
                        </button>
                    </div>
                </form>
            </div>
        </section>
    `;
}

function renderRightSidebarNovaDespesa(grupoId) {
    return renderRightSidebarGrupoAtivo(grupoId);
}