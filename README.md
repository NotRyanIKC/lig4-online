# Lig 4 Online

Projeto final de Programação Mobile: jogo multiplayer em Flutter com Firebase (Firestore + Crashlytics).

**Integrantes:** Benjamin Suzuki, Felipe de Freitas, Lucas Mesquita e Ryan Cavalcanti.

## O jogo

Lig 4 (Connect Four) para dois jogadores em aparelhos diferentes.

1. Um jogador cria a sala e recebe um código de 4 caracteres.
2. O outro digita o código e entra. A partida começa na hora.
3. Na sua vez, o jogador toca numa coluna e a peça cai até a posição livre mais baixa.
4. Vence quem alinhar 4 peças da sua cor na horizontal, vertical ou diagonal.
5. Tabuleiro cheio (42 peças) sem 4 alinhadas: empate.
6. Sair no meio da partida conta como desistência e o outro vence.
7. No fim, os dois podem pedir revanche. Quem começa alterna a cada partida.

## Tecnologia

* Flutter (Dart), app Android
* Cloud Firestore: estado da partida compartilhado em tempo real
* Firebase Crashlytics: monitoramento de crashes e erros não fatais
* shared_preferences: guarda o apelido e um ID aleatório do aparelho

Tudo no plano gratuito (Spark) do Firebase.

## Arquitetura de comunicação

Não existe backend próprio. Cada sala é um documento `rooms/{CODIGO}` no Firestore com o tabuleiro (lista de 42 números), de quem é a vez, os dois jogadores, o vencedor e a linha vencedora.

* **Leitura:** os dois aparelhos escutam o mesmo documento com `snapshots()`. Qualquer mudança chega aos dois em tempo real.
* **Escrita:** toda jogada é feita numa **transação** do Firestore. Dentro dela o app relê a sala, confere se é mesmo a vez daquele jogador e se a coluna tem espaço, aplica a jogada, verifica vitória e grava. Se os dois aparelhos escreverem ao mesmo tempo, o Firestore refaz uma das transações com o dado novo. Por isso o estado nunca diverge.
* **Regras de segurança** (`firestore.rules`): só permitem a coleção `rooms`, exigem tabuleiro de 42 casas e status válido.

Arquivos principais:

| Arquivo | Função |
|---|---|
| `lib/game/lig4_logic.dart` | Regras puras: queda da peça, vitória, empate |
| `lib/game/room.dart` | Modelo da sala (espelho do documento) |
| `lib/services/room_service.dart` | Criar, entrar, jogar, revanche e sair (transações) |
| `lib/services/monitoring.dart` | Tudo do Crashlytics |
| `lib/screens/home_screen.dart` | Apelido, criar sala, entrar por código |
| `lib/screens/game_screen.dart` | Sala de espera, tabuleiro e resultado |
| `lib/screens/diagnostics_screen.dart` | Botões de teste do Crashlytics |
| `test/lig4_logic_test.dart` | Testes das regras do jogo |

## Crashlytics no app

* `FlutterError.onError` e `PlatformDispatcher.instance.onError` mandam qualquer erro não tratado como **crash**.
* Falhas de rede ao criar sala, entrar ou jogar viram **erro não fatal** (`recordError`) com um motivo legível.
* Ações do jogador viram **logs** (`sala criada`, `jogada: jogador 1 coluna 4`) e aparecem na aba Registros do relatório.
* Chaves personalizadas `room_code` e `player_number`, e o ID aleatório do aparelho como identificador (nenhum dado pessoal).
* Tela de testes (ícone de inseto na tela inicial): registrar erro não fatal e forçar crash.

**Crash x erro não fatal x evento de uso**

* **Crash:** falha que fecha o app. O relatório é salvo e enviado na próxima abertura.
* **Erro não fatal:** exceção capturada; o app continua, mas o erro vai para o console com stack trace.
* **Evento de uso:** registro de algo que o usuário fez, sem erro. No Crashlytics entra como log dentro do relatório, para reconstruir o caminho até o problema. (Contagem de eventos para estatística é papel do Google Analytics, não do Crashlytics.)

**Dados que o Crashlytics mostra:** tipo e mensagem da exceção, stack trace, data e hora, versão do app, modelo do aparelho, versão do Android, memória e espaço livres, se o app estava em primeiro plano, logs, chaves personalizadas e quantos usuários foram afetados.

# Passo a passo para rodar

O repositório já é o projeto Flutter completo e já está ligado ao projeto Firebase `lig4-online`. Não precisa rodar `flutterfire configure` de novo.

## 1. Pré-requisitos

* Flutter instalado (`flutter doctor` sem erro na parte de Android)
* Android SDK com **NDK 28.2.13676358** (Android Studio > SDK Manager > SDK Tools > marcar "Show Package Details" > NDK (Side by side))
* Celular Android com depuração USB ligada

## 2. Clonar e rodar

```bash
git clone https://github.com/NotRyanIKC/lig4-online.git
cd lig4-online
flutter pub get
flutter test   # testes das regras do jogo
flutter run    # com o celular plugado
```

## 3. Gerar o APK

```bash
flutter build apk --release
```

O arquivo sai em `build/app/outputs/flutter-apk/app-release.apk`. Mande para o celular (Drive, WhatsApp ou cabo) e instale permitindo fontes desconhecidas.

## Configuração do Firebase (já feita)

Registro do que foi configurado, caso precise refazer em outro projeto:

1. Projeto criado em https://console.firebase.google.com (sem Google Analytics).
2. **Firestore Database** em `southamerica-east1 (São Paulo)`, modo produção, com as regras de `firestore.rules` publicadas.
3. **Crashlytics** ativado no console.
4. App ligado com `firebase login` e `flutterfire configure` (só android), que gerou `lib/firebase_options.dart`, `android/app/google-services.json` e os plugins `google-services` e `crashlytics` no Gradle.

## Testar o Crashlytics (os relatórios podem levar alguns minutos)

1. Abra o app, toque no ícone de inseto e em **Registrar erro não fatal**.
2. Toque em **Forçar crash de teste**. O app fecha. **Abra o app de novo** para o relatório ser enviado.
3. Espere alguns minutos e veja no console em **Crashlytics**. Clique na ocorrência para ver stack trace, versão, aparelho, logs e chaves.
4. Tire print do console funcionando como garantia, caso a internet do laboratório falhe na hora.

# Roteiro da apresentação

1. **Conceito e tecnologia (1 min):** Lig 4 multiplayer em Flutter, estado no Firestore, monitoramento no Crashlytics. Mostrar as regras na tela inicial.
2. **Conectar dois jogadores (1 min):** celular A cria a sala e mostra o código; celular B digita e entra.
3. **Partida completa (2 a 3 min):** jogar até alguém alinhar 4. Mostrar a troca de vez, a peça aparecendo no outro aparelho e a linha vencedora destacada. Se der tempo, mostrar a revanche.
4. **Crashlytics (2 min):** tela de testes, registrar erro não fatal, abrir o console e mostrar a ocorrência (tipo, horário, versão, stack trace, logs da partida, chave `room_code`).
5. **Explicação (1 min):** como a transação garante o estado consistente e como o Crashlytics ajuda a achar e priorizar erros depois que o app está nas mãos dos usuários.

Dica: abram o console do Firestore em **Dados** durante a partida. O documento da sala muda a cada jogada e isso ajuda muito a explicar o multiplayer.

# Problemas comuns

* **"Android sdkmanager did not install NDK":** instale o NDK 28.2.13676358 pelo SDK Manager do Android Studio.
* **Celular não aparece no `flutter devices`:** confira a depuração USB, aceite o aviso no celular e troque o cabo (muitos só carregam).
* **Permission denied no Firestore:** as regras de `firestore.rules` não estão publicadas no console.
* **Crash não aparece no console:** abra o app de novo depois do crash, confira a internet e espere alguns minutos.
* **App fica carregando para sempre:** celular sem internet, ou `google-services.json` de outro projeto.
