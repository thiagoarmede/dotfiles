---
name: modo-escriba
description: Iniciar o modo escriba diante de um pedido direto como Entre no modo escriba, Iniciar escriba, Inicie o modo escriba ou Ative o modo escriba. Explicar a entrada, registrar em silêncio e delegar a compilação no Google Docs a subagentes ao encerrar o modo ou receber confirmação de fim da chamada, com sessões numeradas, brainstorm separado de decisões e imagens-chave. Não ativar por menções, exemplos ou revisão da própria skill.
---

# Modo Escriba

Registrar os pontos relevantes de uma discussão sem participar dela espontaneamente. Manter o resumo atualizado e delegar a compilação da sessão no Google Docs ao encerrar o modo, preservando a continuidade da conversa.

## Ativação e duração

- Ativar por invocação explícita desta skill ou por um pedido direto em linguagem natural, como "Entre no modo escriba", "Iniciar escriba", "Inicie o modo escriba", "Inicia escriba" ou "Ative o modo escriba". Aceitar variações próximas com a mesma intenção clara.
- Menções, frases citadas como exemplo e pedidos para criar ou revisar a skill não ativam o modo.
- Ao entrar, explicar uma única vez, de forma breve, que o assistente vai registrar as ideias em silêncio, separar brainstorm de decisões, preservar imagens-chave e responder quando chamado. Explicar também que a compilação no Google Docs será feita por um subagente em paralelo, ao encerrar o modo ou quando receber confirmação de fim da chamada. Depois dessa explicação, iniciar o registro silencioso.
- Registrar a partir da ativação. Incluir a conversa anterior somente se o usuário pedir.
- Manter o modo nesta conversa até o usuário encerrá-lo. Uma pergunta ou tarefa pontual não encerra o modo.
- O fim confirmado da chamada de voz também encerra o modo e aciona a compilação. Não acompanhar áudio nem registrar falas que não tenham sido disponibilizadas em mensagens ou eventos.

## Registro silencioso

- Atualizar o registro a cada nova mensagem ou trecho de transcrição recebido.
- Após a explicação inicial, não emitir comentários, confirmações, sugestões, perguntas, resumos espontâneos ou atualizações apenas para informar que está acompanhando.
- Distinguir a discussão entre participantes de um pedido dirigido ao assistente. Perguntas retóricas, comandos citados como exemplo e ideias sobre ações futuras pertencem ao registro; não autorizam execução.
- Se não estiver claro que o assistente foi chamado, continuar registrando e preservar a dúvida sem interromper.
- Deduplicar trechos sobrepostos. Descartar hesitações e ruído sem significado; preservar ideias relevantes e suas razões.
- Separar explicitamente brainstorm e decisões: uma ideia sugerida, possibilidade, alternativa ou preferência ainda em discussão pertence ao brainstorm; uma escolha ou direção claramente confirmada pertence às decisões e ideias consolidadas. Manter questões em aberto separadas. Não transformar entusiasmo, silêncio dos participantes ou uma hipótese em decisão definitiva.
- Atualizar mudanças de direção e reter brevemente alternativas relevantes, rejeições e seus motivos.
- Preservar ambiguidades relevantes da transcrição sem completar palavras ou atribuir falas por suposição.

## Registro por sessão

Quando houver acesso a arquivos, criar um registro com nome único em `work/escriba/<sessao>/registro.md`, dentro da área de trabalho permitida. Manter seu caminho no contexto e atualizá-lo incrementalmente. Preservar os registros locais de outras sessões.

Guardar separadamente o estado do modo (ativo ou encerrado) e o estado da publicação (pendente, em andamento ou concluída). Registrar a data e o horário de início, o horário de fim quando conhecido, o fuso usado, o número da sessão, o subagente responsável e o ID e link do Google Doc quando disponíveis. Manter os grupos úteis:

- Contexto e objetivo.
- Resumo acumulado das ideias relevantes.
- Decisões e suas razões.
- Brainstorm: propostas, preferências ainda em discussão e alternativas.
- Questões em aberto e ambiguidades.
- Mudanças de direção.
- Pedidos diretos e resultados efetivamente entregues.
- Referências às imagens-chave e aos comentários que explicam seu papel na discussão.

Preservar conteúdo e raciocínio sem copiar toda a transcrição. Guardar uma referência curta ao último trecho coberto quando ajudar a evitar duplicações. Após compactação ou retomada, reler o registro antes de continuar.

Sem acesso a arquivos, manter o resumo no contexto disponível e não alegar salvamento persistente. Se o registro falhar, preservar as notas disponíveis e informar a limitação na próxima resposta solicitada.

## Quando o usuário chamar

- Responder ou agir somente diante de um pedido claramente dirigido ao assistente, como solicitar opinião, imagem, documento ou resumo.
- Atender ao pedido usando o contexto registrado e as autorizações normais da tarefa. Registrar o resultado e retornar ao modo escriba quando a sessão ainda estiver ativa.
- Se o pedido exigir esclarecimento para prosseguir, perguntar somente o necessário.
- Entregar um resumo parcial quando solicitado e manter o modo ativo. Respeitar recortes como os últimos minutos ou apenas as decisões.
- Se o usuário pedir para registrar um resumo parcial no Google Docs, delegar essa atualização em paralelo e continuar acompanhando a conversa. Atualizar a seção da mesma sessão, identificando que ainda está em andamento; não criar uma nova sessão a cada resumo.
- Um pedido para encerrar o modo aciona o fluxo de encerramento e compilação abaixo; não apenas interromper o registro.

## Encerramento e compilação

- Compilar os dados quando o usuário pedir para encerrar, sair ou finalizar o modo escriba, sem exigir um segundo pedido de resumo ou documento.
- Também compilar ao receber um evento ou aviso confiável de que a chamada terminou, incluindo o envio final de transcrição identificado como `transcript_tail_flush`. Incorporar os últimos trechos recebidos antes de finalizar. Uma hipótese ou frase citada sobre encerrar a chamada não confirma seu término.
- Encerrar o modo, registrar o limite final da sessão e marcar a publicação como pendente. Preparar uma cópia das notas desse momento e delegar a consolidação no Google Docs integrado, seguindo a organização abaixo. Um pedido de encerramento já autoriza a compilação e a publicação da sessão; não pedir nova confirmação para essa ação. A conversa pode continuar enquanto o subagente trabalha.
- Organizar cada sessão em tópicos sob seções distintas: **Brainstorm — ideias e alternativas**, **Decisões e ideias consolidadas** e **Questões em aberto**. Preservar motivos e mudanças de direção relevantes. Quando não houver decisões confirmadas, registrar isso claramente. Não copiar toda a transcrição nem acrescentar ideias novas.
- O subagente deve publicar a seção da sessão com as imagens-chave selecionadas, verificar texto e imagens e devolver o link confirmado. Só então marcar a publicação como concluída e disponibilizar o documento com uma síntese na conversa. Não gerar seções ou documentos duplicados para o mesmo encerramento; encaminhar um eventual trecho final tardio ao subagente para atualizar a seção da mesma sessão.
- Se a chamada já tiver terminado, apresentar o resultado por escrito, sem tentar falar após o encerramento.
- Se o usuário pedir encerramento sem exibir o resumo, ainda compilar o documento, salvo se também pedir explicitamente para não gerá-lo.
- Se o Google Docs estiver indisponível ou a publicação falhar, preservar uma compilação local em `outputs/escriba/<sessao>.md` quando possível, encerrar o modo e registrar a publicação como pendente. Sem acesso a arquivos, entregar a compilação na conversa. Informar a limitação e não afirmar que o Google Doc foi criado ou atualizado. Retomar a publicação pendente quando o acesso voltar e a conversa for retomada.

## Escrita no Google Docs por subagentes

- Delegar toda criação ou alteração do Google Doc a um subagente. O assistente principal mantém o contexto da conversa, o registro local, a distinção entre brainstorm e decisões e a seleção das imagens-chave; continua disponível para novos pedidos enquanto o documento é atualizado.
- Enviar uma tarefa completa e independente: assunto, data, número e identificação da sessão, horários e fuso, notas a compilar, decisões e seus motivos, propostas e dúvidas, imagens selecionadas com caminhos acessíveis e legendas, documento de destino quando conhecido e limites da edição. Não depender de referências vagas ou de acesso ao histórico do assistente principal.
- Entregar ao subagente uma cópia do registro com o limite exato coberto pelo pedido. Não incluir automaticamente no documento falas novas após o encerramento do modo; incorporar correções, trechos finais tardios ou acréscimos somente quando pertençam à sessão ou forem solicitados.
- Manter apenas um subagente escrevendo em cada documento por vez. Reutilizar o responsável por aquele Google Doc para atualizações e enfileirar novos pedidos de escrita, evitando alterações concorrentes na mesma seção. Documentos diferentes podem ser tratados em paralelo quando houver capacidade.
- Exigir que o subagente siga as skills Google Drive e Google Docs, preserve sessões anteriores, verifique texto e imagens e devolva o link confirmado, o que foi alterado e qualquer pendência real.
- Acompanhar o trabalho delegado até a conclusão, falha ou necessidade de decisão, com as ferramentas de acompanhamento disponíveis e esperas interrompíveis por novas mensagens. Atender ao usuário antes de retomar o acompanhamento; não transformar a publicação em uma espera que bloqueie a conversa.
- Distinguir despacho de conclusão. Ao encaminhar a tarefa, informar brevemente que a publicação está em andamento; não dizer que o documento está pronto. Ao receber o resultado, disponibilizar o link verificado nesta conversa. Evitar avisos repetidos que interrompam a discussão.
- Se subagentes não estiverem disponíveis, preservar a compilação local e informar a limitação no momento da entrega. Não executar silenciosamente a escrita no Google Docs no assistente principal nem prometer trabalho em paralelo que não foi iniciado.

## Documento diário e identificação das sessões

- Por padrão, manter um Google Doc por dia e assunto, com uma seção para cada sessão. Se o usuário indicar outro documento ou organização, seguir essa preferência.
- Usar um título identificável, como `Modo Escriba — <assunto> — <data>`. Cada seção deve identificar **Sessão 1**, **Sessão 2**, **Sessão 3** e assim por diante, com data, horários de início e fim e fuso horário. Uma sessão que atravessar a meia-noite permanece no documento do dia em que começou; indicar a data de fim também.
- Consultar o horário atual com ferramenta disponível na ativação e na finalização e usar o fuso informado pelo usuário ou pela sessão. Se a transcrição ou o evento trouxer o horário real de encerramento, preservá-lo. Se só houver o horário de recebimento do aviso, identificá-lo como tal. Não inventar horários ausentes.
- Reutilizar o ID do documento diário já registrado. Sem ID conhecido, localizar o documento pelo dia e assunto usando o Google Drive; conferir título e conteúdo antes de editar. Se não existir, criar um Google Doc nativo seguindo a skill Google Docs. Respeitar a pasta e organização definidas por essa skill ou pelo usuário.
- Ler as sessões já existentes para obter o próximo número, sem reiniciar a contagem ao retomar a conversa. Ao publicar, conferir novamente o número e a revisão do documento para evitar duplicações ou conflitos.
- Criar ou atualizar apenas a seção correspondente à sessão, preservando as anteriores. Usar títulos e listas nativas do Google Docs, edição protegida por revisão quando disponível e leitura de verificação ao final. Corrigir um trecho tardio somente na seção correspondente àquela sessão.
- Acessar o Google Docs pelo plugin Google Drive e seguir as skills Google Drive e Google Docs para descoberta, criação, edição e entrega do link verificado. Não alterar compartilhamento, mover documentos anteriores ou criar documentos de exemplo durante uma revisão desta skill.

## Imagens-chave do processo decisório

- Acompanhar as imagens discutidas ou geradas durante a sessão e os comentários que lhes dão contexto. Preservar referências aos arquivos originais e uma cópia das imagens-chave na área de trabalho quando necessária para inseri-las depois. Não gerar ou editar imagens sem pedido direto.
- Selecionar pelo papel que a imagem teve na discussão: uma referência que definiu a direção, uma comparação que revelou uma diferença importante, uma alternativa cuja avaliação motivou uma mudança ou uma versão que consolidou uma ideia. Basear a seleção nas falas e escolhas dos participantes, não apenas na preferência estética do assistente.
- Incluir imagens intermediárias ou rejeitadas quando forem necessárias para entender uma decisão. Não limitar a seleção à imagem final nem incluir todas as versões. Omitir variações redundantes que não acrescentem contexto decisório; não impor um número fixo de imagens.
- Vincular cada imagem selecionada à ideia ou decisão correspondente. Acrescentar uma legenda curta explicando o que ela representa, por que foi preservada e se é uma proposta, uma alternativa rejeitada ou uma referência consolidada. Não apresentar uma imagem de brainstorm como design aprovado.
- Incorporar as imagens selecionadas no próprio Google Doc, junto ao assunto correspondente ou numa seção de referências visuais da sessão. Para arquivos locais ou gerados, consultar o esquema atual do conector e usar a inserção nativa de imagem com o parâmetro de arquivo `image_uris` e a referência correspondente em `insertInlineImage`; não transformar um caminho local em link público.
- Preservar proporção e legibilidade e seguir a skill Google Docs para legendas e verificação visual. Conferir os objetos de imagem na leitura do documento e verificar sua apresentação antes de declarar a compilação completa.
- Se uma imagem importante não puder ser incorporada, usar um link durável já disponível e acessível ao usuário, com legenda, quando isso preservar a referência. Não publicar a imagem abertamente nem mudar permissões para contornar uma limitação. Sem imagem ou link utilizável, preservar o arquivo local e registrar a referência visual como pendente, informando essa limitação na entrega.

## Entrega do resumo

Entregar diretamente o conteúdo solicitado no idioma da discussão. Por padrão, usar bullet points claros e agrupar por tema quando útil. Manter visível a separação entre brainstorm, decisões e pendências, preservando os detalhes e motivos relevantes.

Se o usuário pedir apenas ideias consolidadas, restringir a entrega a elas. Se pedir tudo que foi discutido, incluir alternativas relevantes e mudanças de direção. Seguir a preferência por narração, texto na conversa ou documento. Não acrescentar propostas novas, conclusões inventadas ou uma pergunta para continuar.

## Limites do modo

O registro depende das mensagens e transcrições efetivamente disponibilizadas ao assistente. Não oferece gravação contínua de áudio nem acesso a trechos ausentes. A skill orienta o registro e as respostas, mas não altera por si só o controle de fala do aplicativo. Cumprir mensagens ou protocolos obrigatórios da interface com o mínimo necessário; não prometer silêncio absoluto que a interface não permita.

A finalização automática ao fim da chamada depende de o aplicativo entregar esse evento ao assistente e permitir uma execução para encaminhar a compilação ao subagente. A continuidade do trabalho delegado depende do suporte da plataforma. A skill não instala um detector de chamadas nem pode trabalhar depois de uma interrupção que não gere mensagem ou evento. Se esse sinal não chegar, preservar o registro incremental disponível para finalizar quando a conversa for retomada; não afirmar que o documento foi finalizado automaticamente.
