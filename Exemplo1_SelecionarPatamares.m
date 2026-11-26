%% AET | Exemplo 1 — Selecionar janelas em patamares de carga
% Questão: quanto muda a deformação média se incluirmos o transitório?
% Dados simulados de flexão quase estática, com força em N e deformação em µε.
% As duas condições correspondem a duas espessuras de uma secção retangular.
%
% 1. Corre o script e observa os três eventos de carga no gráfico.
% 2. Modifica espera_s e margemFinal_s até que as janelas representem
%    a resposta estabilizada. Repete a observação noutro ensaio.
% 3. Compara a deformação média no patamar inteiro com a da janela.
% 4. Guarda a seleção para o Exemplo 2. O CSV de referência pode ser usado
%    como ponto de partida nesse exercício.

%% 1. Ler os sinais e configurar a seleção
pasta = fileparts(mfilename('fullpath'));
ficheiroDados = fullfile(pasta, 'sinais_viga_simulados.csv');
assert(isfile(ficheiroDados), ...
    'Coloca sinais_viga_simulados.csv na mesma pasta do script.');
dados = readtable(ficheiroDados);
ids = unique(string(dados.EnsaioID), 'stable');

ensaioVisualizado = "E01";   % Experimenta também "E02" e "E08".

% O protocolo indica o início e o fim de cada comando de carga em segundos.
% Os mesmos instantes aplicam-se a todos os ensaios deste ficheiro.
inicioPatamar_s = [5; 21; 37];
fimPatamar_s    = [17; 33; 49];

% Alterar estes valores é a tarefa principal. Um valor por patamar.
espera_s       = [0; 0; 0];  % Tempo após a subida da carga.
margemFinal_s  = [0; 0; 0];  % Tempo excluído antes da descarga.
guardarCSV = false;          % Muda para true quando terminares a seleção.

inicioJanela_s = inicioPatamar_s + espera_s;
fimJanela_s = fimPatamar_s - margemFinal_s;
assert(all(espera_s >= 0 & margemFinal_s >= 0 & ...
    inicioJanela_s < fimJanela_s), ...
    'Usa margens não negativas e mantém o início antes do fim.');

%% 2. Construir a tabela de janelas para todos os ensaios
nPatamares = numel(inicioPatamar_s);
nEnsaios = numel(ids);
janelas = table(repelem(ids, nPatamares), ...
    repmat((1:nPatamares)', nEnsaios, 1), ...
    repmat(inicioJanela_s, nEnsaios, 1), ...
    repmat(fimJanela_s, nEnsaios, 1), ...
    'VariableNames', {'EnsaioID','Patamar','Inicio_s','Fim_s'});

%% 3. Inspecionar a seleção e comparar as médias num ensaio
ensaio = dados(string(dados.EnsaioID) == ensaioVisualizado, :);
assert(~isempty(ensaio), 'Usa um EnsaioID que exista no CSV de sinais.');
t = ensaio.Tempo_s;
deformacao = ensaio.Deformacao_ue;

figure('Name', char("Seleção de patamares | " + ensaioVisualizado), ...
    'Color', 'w');
axForca = subplot(2,1,1);
plot(t, ensaio.Forca_N, 'Color', [0.16 0.33 0.58], 'LineWidth', 1);
ylabel('Força (N)');
title("Ensaio " + ensaioVisualizado + " | " + string(ensaio.Condicao(1,:)), ...
    'Interpreter', 'none');
grid on

axDeformacao = subplot(2,1,2);
plot(t, deformacao, 'Color', [0.34 0.24 0.53], 'LineWidth', 1);
xlabel('Tempo (s)');
ylabel('Deformação (µε)');
grid on

linkaxes([axForca, axDeformacao], 'x');
xlim(axDeformacao, [t(1), t(end)]);
hold(axDeformacao, 'on');

mediaPatamar_ue = zeros(nPatamares, 1);
mediaJanela_ue = zeros(nPatamares, 1);
nAmostras = zeros(nPatamares, 1);
corJanela = [0.00 0.50 0.38];
for k = 1:nPatamares
    % Intervalos [início, fim): exclui a amostra no instante da descarga.
    patamar = t >= inicioPatamar_s(k) & t < fimPatamar_s(k);
    janela = t >= inicioJanela_s(k) & t < fimJanela_s(k);
    nAmostras(k) = nnz(janela);
    assert(nAmostras(k) >= 2, 'Aumenta a janela do patamar %d.', k);
    mediaPatamar_ue(k) = mean(deformacao(patamar));
    mediaJanela_ue(k) = mean(deformacao(janela));

    for ax = [axForca, axDeformacao]
        xline(ax, inicioPatamar_s(k), ':', 'Color', [0.35 0.35 0.35]);
        xline(ax, fimPatamar_s(k), ':', 'Color', [0.35 0.35 0.35]);
        xline(ax, inicioJanela_s(k), '--', 'Color', corJanela, 'LineWidth', 1.2);
        xline(ax, fimJanela_s(k), '--', 'Color', corJanela, 'LineWidth', 1.2);
    end
    plot(axDeformacao, [inicioJanela_s(k), fimJanela_s(k)], ...
        [mediaJanela_ue(k), mediaJanela_ue(k)], ...
        'Color', corJanela, 'LineWidth', 2);
end
title(axDeformacao, 'Pontilhado: patamar | Tracejado verde: janela | Verde contínuo: média');

delta_ue = mediaJanela_ue - mediaPatamar_ue;
comparacao = table((1:nPatamares)', nAmostras, mediaPatamar_ue, ...
    mediaJanela_ue, delta_ue, 'VariableNames', ...
    {'Patamar','AmostrasJanela','MediaPatamar_ue','MediaJanela_ue','Delta_ue'});
disp(comparacao);

%% 4. Exportar as janelas escolhidas
% O Exemplo 2 pode usar este CSV ou janelas_patamares_referencia.csv.
% Cada linha contém os limites de uma janela para um ensaio e um patamar.
if guardarCSV
    destino = fullfile(pasta, 'janelas_patamares.csv');
    writetable(janelas, destino);
    fprintf('Foram gravadas %d janelas em %s\n', height(janelas), destino);
end
