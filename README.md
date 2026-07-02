# RespiraBem

![Swift](https://img.shields.io/badge/Swift-5.0-orange?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/SwiftUI-iOS-blue?logo=apple&logoColor=white)
![Core ML](https://img.shields.io/badge/Core%20ML-On--device-lightgrey?logo=apple&logoColor=black)
![Status](https://img.shields.io/badge/status-protótipo%20acadêmico-green)

RespiraBem é um aplicativo iOS desenvolvido em SwiftUI para apoiar a triagem respiratória por meio de áudio captado pelo microfone do iPhone. O app utiliza um modelo Core ML integrado ao projeto para classificar padrões sonoros respiratórios diretamente no dispositivo, sem depender de envio do áudio para servidores externos.

> Importante: este projeto é um protótipo acadêmico. Ele não realiza diagnóstico médico e não substitui avaliação, orientação ou tratamento profissional.

## Visão Geral

O objetivo do RespiraBem é demonstrar como recursos nativos do iOS podem ser usados para criar uma experiência simples de análise respiratória local:

- captura de áudio com `AVFoundation`;
- classificação sonora com `SoundAnalysis`;
- inferência local com `Core ML`;
- interface declarativa construída em `SwiftUI`;
- resultado estabilizado após uma janela curta de análise.

O app apresenta uma tela principal de análise, uma tela com informações sobre o funcionamento do protótipo e uma área com dicas de bem-estar respiratório.

## Principais Recursos

- **Classificação respiratória por áudio**  
  O microfone capta uma pequena janela de áudio e o app processa o som com um modelo Core ML embarcado.

- **Inferência local no iPhone**  
  A classificação é executada no próprio dispositivo, priorizando privacidade e reduzindo a dependência de internet.

- **Resultado com confiança estimada**  
  O app calcula um resultado final com base nas classificações coletadas durante a janela de análise.

- **Filtro contra instabilidade inicial**  
  O primeiro segundo da captura é ignorado para reduzir ruídos de inicialização do microfone/modelo.

- **Tratamento de resultados inconclusivos**  
  Quando não há confiança ou margem suficiente entre classes, o app retorna uma resposta inconclusiva.

- **Dicas respiratórias educativas**  
  Inclui orientações simples e um exercício guiado de respiração.

## Classes do Modelo

O projeto trabalha com as seguintes saídas exibidas ao usuário:

| Classe interna | Exibição no app | Significado |
| --- | --- | --- |
| `Saudavel` | Saudável | Padrão mais próximo dos exemplos respiratórios saudáveis. |
| `Alterado` | Alterado | Padrão semelhante a sons respiratórios alterados usados no treinamento. |
| `Silencio_Ruido` | Silêncio / Ruído | Áudio sem respiração útil ou com interferência significativa. |
| `Inconclusivo` | Inconclusivo | Resultado sem estabilidade suficiente para uma classificação confiável. |

## Como Funciona

1. O usuário inicia a classificação.
2. O app solicita permissão de microfone, caso ainda não tenha sido concedida.
3. Uma sessão de áudio é ativada em modo de medição.
4. O áudio é enviado para `SNAudioStreamAnalyzer`.
5. O modelo Core ML classifica os trechos de áudio.
6. Predições fracas são descartadas.
7. O app calcula um placar ponderado pela confiança das predições.
8. Ao final da janela de análise, o resultado é exibido na interface.

A análise atual usa uma janela de aproximadamente **8 segundos**.

## Arquitetura

```text
RespiraBem/
├── RespiraBemApp.swift          # Entrada principal do app
├── ContentView.swift            # Interface SwiftUI e telas principais
├── AudioClassifier.swift        # Captura de áudio, SoundAnalysis e Core ML
├── RespiraBemClassifier_v1.mlmodel
└── RespiraBem_v2 .mlmodel       # Modelo usado pela classificação atual
```

### `AudioClassifier`

Responsável por:

- solicitar permissão de microfone;
- configurar `AVAudioSession`;
- iniciar e parar o `AVAudioEngine`;
- carregar o modelo `RespiraBem_v2`;
- criar a requisição `SNClassifySoundRequest`;
- receber resultados via `SNResultsObserving`;
- consolidar as predições em um resultado final.

### `ContentView`

Responsável por:

- exibir a tela de análise;
- apresentar resultado, confiança e status;
- organizar as abas de informações e dicas;
- fornecer feedback visual durante a classificação.

## Requisitos

- macOS com Xcode instalado;
- iPhone ou simulador compatível com o alvo do projeto;
- permissão de microfone para executar a classificação real;
- Swift 5.0;
- projeto iOS com SwiftUI, AVFoundation, SoundAnalysis e Core ML.

> Observação: para testar a captura real de áudio, prefira executar em um dispositivo físico, já que o simulador pode ter limitações relacionadas ao microfone e ao ambiente de áudio.

## Como Executar

1. Clone o repositório:

   ```bash
   git clone git@github.com:Pedrogui29/RespiraBem.git
   ```

2. Abra o projeto no Xcode:

   ```bash
   open RespiraBem/RespiraBem.xcodeproj
   ```

3. Selecione um dispositivo ou simulador.

4. Compile e execute com `Cmd + R`.

5. Ao iniciar a análise, permita o uso do microfone.

## Privacidade

O RespiraBem foi projetado para executar a classificação localmente no iPhone. A proposta do protótipo é evitar o envio do áudio para servidores externos durante a análise.

Ainda assim, por ser um protótipo acadêmico, recomenda-se revisar o código, as permissões e o comportamento do app antes de qualquer uso fora de ambiente de estudo ou demonstração.

## Limitações

- Não é um dispositivo médico.
- Não fornece diagnóstico.
- Não substitui avaliação profissional.
- Pode ser afetado por ruído ambiente, posição do celular, qualidade do microfone e forma de captação.
- A qualidade da classificação depende diretamente dos dados usados no treinamento do modelo.
- Resultados inconclusivos são esperados quando o áudio não apresenta estabilidade suficiente.

## Tecnologias Utilizadas

- Swift
- SwiftUI
- AVFoundation
- SoundAnalysis
- Core ML
- Xcode

## Próximos Passos Possíveis

- Adicionar testes automatizados para a lógica de consolidação do resultado.
- Criar uma tela de histórico local das análises.
- Adicionar instruções visuais para posicionamento do celular.
- Melhorar o empacotamento e nomeação dos modelos Core ML.
- Incluir documentação sobre o processo de treinamento do modelo.
- Adicionar capturas de tela do app ao README.

## Autor

Desenvolvido por **Pedro Oliveira**.

Repositório: [github.com/Pedrogui29/RespiraBem](https://github.com/Pedrogui29/RespiraBem)

## Aviso Médico

O RespiraBem tem finalidade educacional e experimental. Em caso de falta de ar, dor, chiado persistente, febre, piora clínica ou qualquer sintoma importante, procure atendimento médico.

