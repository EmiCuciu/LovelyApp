# Lovely — pași de configurare pentru owner

Acest document conține doar acțiunile care necesită conturi, credențiale, decizii de produs sau acces la servicii externe. Pașii sunt separați în „acum” și „mai târziu”, ca să nu configurezi servicii înainte ca aplicația să fie pregătită pentru ele.

Stack-ul V1 este ales să nu aibă costuri recurente obligatorii: Flutter + Drift/SQLite + Supabase Free, cu Cloudflare Pages Free pentru buildul web opțional. GitHub Actions/Releases, emailul tranzacțional free și notificările locale completează fluxul. Costurile one-time și limitele gratuite sunt marcate explicit mai jos.

## Reguli pentru secrete

- Nu publica parole, chei private, `service_role`, parole de keystore sau certificate în chat, Git, capturi de ecran sau tickete.
- Păstrează credențialele într-un password manager.
- Cheia publică Supabase (`anon`/`publishable`) poate ajunge în aplicație numai după ce RLS este implementat și testat. Cheia `service_role` nu intră niciodată în aplicația Flutter sau în repository.
- Fișierele `.env`, `key.properties`, `*.jks` și `*.keystore` sunt deja ignorate de Git. Verifică totuși `git status` înainte de fiecare commit.
- Nu presupunem criptare end-to-end în V1. Comunicarea va folosi TLS, acces controlat prin RLS și storage privat.

## 1. GitHub — remote configurat, verifică autentificarea

Remote-ul local este deja configurat:

```text
origin  git@github.com:EmiCuciu/LovelyApp.git
```

Branch-ul `chore/app-design` urmărește `origin/chore/app-design`. Dacă pushul eșuează, autentifică GitHub CLI sau cheia SSH, apoi rulează din nou comanda de publicare.

### 1.1 Verifică repository-ul și remote-ul

1. Confirmă că repository-ul `EmiCuciu/LovelyApp` este cel dorit.
2. Rulează:

```powershell
git remote -v
git status
```

3. Dacă remote-ul lipsește, adaugă-l cu URL-ul real:

```powershell
git remote add origin https://github.com/<OWNER>/<REPO>.git
```

Pentru SSH, folosește `git@github.com:<OWNER>/<REPO>.git` și cheia asociată contului.

### 1.2 Autentificare și publicare

Pentru HTTPS + GitHub CLI:

```powershell
gh auth login
git push -u origin chore/app-design
```

După review, branch-ul poate fi integrat în `main` printr-un pull request. Nu forța push peste istoricul altcuiva.

Repository-ul privat consumă din minutele GitHub Free pentru Actions. Un repository public are runneri standard gratuit, dar expune codul; nu îl face public doar pentru a economisi minute și nu pune niciodată secrete în cod sau în buildul web.

## 2. Decizii de produs — necesare înainte de integrarea backend

Răspunsurile și datele lor sunt în `docs/DECISIONS.md` → *2026-12-19 — Owner product decisions*; nu mai există decizii de produs deschise pentru V1:

- [x] Numele afișat final: **Varvara & Emi**; identificatorii tehnici rămân `Lovely`/`lovely_app` până la release (`docs/DECISIONS.md`, 2026-12-19).
- [x] Iconul aplicației: o inimă cu gradient roz, care înlocuiește monograma `L` din prototip; assetul și exporturile (Android, Windows, web) se fac în #43 și #48 (`docs/DECISIONS.md`, 2026-12-19).
- [x] Metoda de autentificare: email + parolă cu confirmarea emailului activată, plus autentificare cu **Google** prin Supabase Auth; magic link/OTP amânate (`docs/DECISIONS.md`, 2026-12-19).
- [x] Regiunea Supabase de producție: `eu-west-1` (`lovely`), decizia ownerului. Proiectul de test `TEST-LovelyApp` este în `eu-central-1` doar pentru că a fost creat după cel de producție; regiunea lui nu este o decizie de produs (`docs/DECISIONS.md`, 2026-12-19).
- [x] Planul **Supabase Free** pentru V1, fără billing, și limitele free acceptate: 500 MB DB, 1 GB Storage, 50 MB per fișier, pauză după 7 zile de activitate redusă, fără SLA (`docs/DECISIONS.md`, 2026-12-17 și 2026-12-19).
- [x] Distribuția Android pentru V1: GitHub Releases/direct APK; Google Play rămâne opțional (`docs/DECISIONS.md`, 2026-12-19).
- [x] Distribuția Windows pentru V1: installer descărcabil din GitHub Releases; Microsoft Store/MSIX rămâne opțional (`docs/DECISIONS.md`, 2026-12-19).
- [x] Video: rămâne în afara V1; orice video în V1.2+ necesită întâi o decizie de cost/stocare (#60) (`docs/DECISIONS.md`, 2026-12-19).
- [x] Application ID Android final pentru V1: `com.lovely.lovely_app`, valoarea deja folosită în `app/android/app/build.gradle.kts`; nu e nevoie de redenumire (`docs/DECISIONS.md`, 2026-12-19).
- [x] Domeniu și email de suport: fără domeniu plătit în V1; pagina de confidențialitate/suport stă pe URL-ul gratuit al hostului web, iar suportul folosește o căsuță gratuită. Valorile exacte se aleg la configurare (#14, #46) (`docs/DECISIONS.md`, 2026-12-19).
- [x] Vizibilitatea repository-ului: rămâne **public**, pentru runneri GitHub Actions gratuiți și GitHub Releases (`docs/DECISIONS.md`, 2026-12-19).

## 3. Supabase Free — creează proiectul, nu aplica schema draft

### 3.1 Creează proiectul

1. Autentifică-te în Supabase Dashboard.
2. Creează o organizație dacă nu există una.
3. Creează proiectul cu numele ales și regiunea decisă mai sus.
4. Generează o parolă puternică pentru baza de date și salvează-o în password manager.
5. Așteaptă finalizarea provizionării proiectului.

### 3.2 Salvează identificatorii publici ai proiectului

Din setările API ale proiectului, notează în password manager sau în configurația locală securizată:

- Project URL;
- cheia `anon`/`publishable` pentru client;
- `service_role` numai pentru administrare server-side, dacă va fi necesar ulterior; nu o furniza pentru aplicația Flutter.

Aplicația nu consumă încă acești parametri. Configurarea runtime va fi adăugată împreună cu integrarea Supabase; nu crea un fișier de configurare public presupunând că backend-ul deja funcționează.

### 3.3 Limitele Free care contează pentru V1

Planul Free include 500 MB bază de date, 1 GB Storage, 50 MB per fișier, 50k MAU, 200 conexiuni Realtime concurente și 2M mesaje Realtime/lună. Nu este documentată o cerință de card pentru Free; verifică totuși dashboardul înainte de lansare.

Proiectele Free se pot pauza după 7 zile de activitate redusă și pot fi restaurate timp de până la 1 an. Pentru doi utilizatori activi riscul este mic, dar nu trata planul ca pe un SLA. Păstrează exportul ZIP la zi și testează restaurarea.

Workflow-ul `supabase-keepalive` apelează RPC-ul `keepalive` la fiecare 3 zile și deschide un issue GitHub când apelul sau reactivarea programării eșuează. Cere secretele Actions `SUPABASE_TEST_URL`, `SUPABASE_TEST_ANON_KEY`, `SUPABASE_PROD_URL`, `SUPABASE_PROD_ANON_KEY`. Până când migrația `0007_keepalive.sql` este aplicată (`docs/MIGRATIONS.md`), workflow-ul citește în schimb `profiles`.

### 3.4 Migrații versionate (TEST → PRODUCTION)

Nu aplica SQL manual în dashboard pentru schimbări de schemă. Fluxul complet (CLI, `supabase migration list`, `db push` pe TEST apoi pe PRODUCTION, regulile „nu edita migrații aplicate”, backup înainte de producție) este în [`docs/MIGRATIONS.md`](MIGRATIONS.md).

Rezumat: fișier nou în `supabase/migrations/` → teste CI (`supabase test db`) → push pe `TEST-LovelyApp` + verificare manuală → backup → push pe `lovely` (producție, goală până la go-live #47). Referințele de proiect/credite rămân doar în password manager / secrete CI / `.temp` local (gitignored), nu în repo.

### 3.5 Reguli pentru repository-ul public

Repository-ul este public (vezi `docs/DECISIONS.md`): tot ce se commitează este vizibil pentru oricine, inclusiv în istoric.

- Nu commita referințe de proiect Supabase, adrese de email, keystore-uri (`*.keystore`, `*.jks`, `key.properties`), chei private (`*.pem`), `google-services.json` sau fișiere `.env`.
- Logurile și artefactele GitHub Actions sunt lizibile public. CI nu trebuie să afișeze secrete și nu trebuie să încarce artefacte care le conțin. `checks.yml` nu folosește acum secrete și nu încarcă artefacte; păstrează așa.
- Dacă un secret a fost commitat, consideră-l compromis: rotește-l, apoi decide împreună cu proprietarul dacă se rescrie istoricul.

### 3.6 Backup criptat săptămânal

Planul Free nu oferă backupuri descărcabile. Pașii compleți sunt în [`docs/BACKUP.md`](BACKUP.md):

- [ ] Instalează `age` și uneltele client PostgreSQL 17; generează cheia `age` în afara repository-ului și păstrează cheia privată offline.
- [ ] Completează `ops/backup/backup.config.json` (ignorat de Git) și rulează primul backup.
- [ ] Programează rularea săptămânală în Task Scheduler.
- [ ] Restaurează primul backup în `TEST-LovelyApp`, notează-l în jurnalul din `docs/BACKUP.md` și repetă cel puțin la 6 luni.

## 4. Autentificare și email — configurează când începe integrarea Auth

1. În Supabase, deschide **Authentication → Providers** și activează metodele alese (`docs/DECISIONS.md`, 2026-12-19): **Email + parolă** cu confirmarea emailului activată, plus **Google**. Magic link/OTP nu se activează în V1.
2. Pentru **Google**, creează un proiect în Google Cloud Console și un OAuth Client ID de tip „Web application” (gratuit), apoi copiază Client ID/Secret în providerul Google din Supabase. Adaugă în Google Cloud redirect URL-ul Supabase (`https://<project-ref>.supabase.co/auth/v1/callback`) și în Supabase **Site URL**/redirect URL-urile aplicației. Contul Google al ownerului este cel care creează acest client.
3. Pentru dezvoltare, folosește două adrese de email la care ai acces: una pentru fiecare partener.
4. Pentru producție, lasă confirmarea emailului activată și configurează un SMTP propriu. Serverul SMTP implicit trimite doar 2 emailuri/oră către adresele echipei și nu este potrivit pentru utilizatori reali.
5. Folosește un furnizor free cu SMTP, de exemplu Resend Free: 3.000 emailuri/lună, 100/zi și 3 domenii. Resend free trimite către destinatari arbitrari numai de pe un domeniu verificat, deci fără domeniu plătit rămâne doar un cont SMTP gratuit (de exemplu un mailbox existent) sau adresa de test Resend. Brevo este o alternativă, dar verifică în cont cota numerică actuală înainte de a promite o limită.
6. După configurarea SMTP custom, Supabase permite până la 30 emailuri/oră din dashboard. Verifică domeniul de trimitere, SPF/DKIM și livrarea către ambii parteneri.
7. Configurează **Site URL** cu URL-ul gratuit al hostului web (fără domeniu plătit în V1); schimbă-l doar dacă ownerul cumpără ulterior un domeniu.
8. În **Authentication → URL Configuration**, pune `com.lovely.lovelyapp://auth-callback` la **Site URL** și în **Redirect URLs**, pe TEST și PRODUCTION (`docs/DECISIONS.md`, 2026-12-25).
9. Fă aceleași setări în **ambele** proiecte, TEST și PRODUCTION (aplicația depinde de ele):
   - **Authentication → Email Templates**: șabloanele *Confirm signup*, *Reset password* și *Change email address* conțin atât `{{ .ConfirmationURL }}`, cât și `{{ .Token }}` (codul care se poate scrie în aplicație).
   - **Authentication → Providers → Email → Email OTP length**: `8`.
   - **Authentication → URL Configuration**: `com.lovely.lovelyapp://auth-callback` la **Site URL** și în **Redirect URLs**.
   - Parola minimă: `10`; confirmarea emailului: activată.
   Stack-ul local are aceleași valori în `supabase/config.toml` și `supabase/templates/`.
10. Testează crearea contului cu email + parolă, login-ul cu Google, confirmarea, login/logout și resetarea parolei pentru ambele conturi.

Nu dezactiva confirmarea emailului în producție doar pentru a scurta testarea. Emailul free este best-effort; nu promite livrare garantată.

## 5. Couple space și teste de securitate — necesare înainte de date reale

Pregătește două conturi de test și un al treilea cont care nu aparține cuplului.

Scenariile obligatorii după implementarea RLS:

- [ ] Un cont creează spațiul și generează o invitație de unică folosință, valabilă 24 de ore.
- [ ] Al doilea cont acceptă invitația; refolosirea ei eșuează.
- [ ] Al treilea cont nu poate citi sau modifica datele cuplului.
- [ ] Un al treilea membru activ nu poate intra în același spațiu.
- [ ] Nota privată și capsula secretă nu sunt vizibile partenerului prin API înainte de dezvăluire.
- [ ] O perspectivă sigilată nu poate fi citită de partener înainte de îndeplinirea regulii de dezvăluire.
- [ ] Un utilizator nu poate modifica autorul sau `couple_id` printr-un update manual.
- [ ] Ștergerea și restaurarea respectă drepturile de ownership și vizibilitate.

Filtrarea din interfață nu înlocuiește aceste verificări la nivel de server.

## 6. Storage — creează bucket-ul doar împreună cu politicile

1. Creează bucket-ul `memories` ca **private**, nu public.
2. Nu introduce fotografii reale înainte de testarea politicilor.
3. Politicile trebuie să verifice membership-ul cuplului, vizibilitatea entry-ului și ownership-ul obiectului.
4. Folosește URL-uri semnate cu durată scurtă pentru citire.
5. Testează accesul cu ambele conturi ale cuplului și respingerea celui de-al treilea cont.
6. Definește limite pentru dimensiune, tip MIME și ștergerea obiectelor orfane.
7. Respectă limita Free de 1 GB Storage și 50 MB per fișier. Compress fotografii înainte de upload, păstrează originalele doar local când este nevoie și nu activa video în V1 (`docs/DECISIONS.md`, 2026-12-17; orice video în V1.2+ cere întâi o decizie de cost/stocare, #60).
8. Curățarea coșului (migrarea `0019_trash_purge_job.sql`) rulează zilnic prin `pg_cron`. Ca să șteargă și fișierele din Storage, creează în Vault, pe TEST și apoi pe PROD, secretele `storage_api_url` (URL-ul proiectului) și `storage_service_key` (cheia `service_role`): `select vault.create_secret('<valoare>', '<nume>');`. Fără ele, rândurile expirate se șterg, dar fișierele rămân. Cheia `service_role` nu intră în aplicație sau în Git.

Exportul actual include doar fotografiile locale demo. Descărcarea originalelor cloud va fi adăugată după Storage și sync.

## 7. Notificări — locale și remote (Android)

Notificările locale funcționează fără configurare. Pe Android, partenerul primește în plus o notificare remote (Firebase Cloud Messaging) când cealaltă perspectivă este gata, chiar dacă aplicația lui nu s-a sincronizat. Windows și web folosesc doar mementourile locale.

Mesajul FCM nu conține text, nume sau date: doar tipul `perspective`. Textul („Te așteaptă ceva în Lovely”) este al telefonului, în limba aplicației, și respectă comutatorul *Perspective gata*, orele de liniște și modul discret (ascuns de pe ecranul blocat).

### 7.1 Pași pe fiecare proiect Supabase (întâi TEST, apoi PRODUCTION)

1. Proiectul Firebase există, cu aplicația Android `com.lovely.lovely_app`. FCM este no-cost pe Spark.
2. Aplică migrația `0028_push_notifications.sql`: `supabase link --project-ref <REF>`, apoi `supabase db push` (`docs/MIGRATIONS.md`).
3. Secretul funcției `FCM_SERVICE_ACCOUNT_B64` (JSON-ul unui service account din Firebase → Project settings → Service accounts, codificat base64). Pe TEST există deja; pe PRODUCTION: `supabase secrets set FCM_SERVICE_ACCOUNT_B64=<valoare>`. Nu îl pune în Git sau în aplicație.
4. Publică funcția: `supabase functions deploy notify-partner`.

Nu sunt necesare secrete Vault, triggere sau joburi: aplicația care marchează perspectiva apelează funcția după sincronizare, iar serverul stabilește singur cine și ce anunță. Fără secret, funcția nu trimite nimic.

### 7.2 Buildurile

- Local: pune `google-services.json` în `app/android/app/` (ignorat de Git). Fără el, aplicația se construiește normal, doar fără notificări remote.
- Release din GitHub: adaugă în environment-ul `production` secretul `GOOGLE_SERVICES_JSON_B64`, altfel APK-ul publicat nu primește notificări remote:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes('app\android\app\google-services.json')) | gh secret set GOOGLE_SERVICES_JSON_B64 --env production
```

### 7.3 Verificare pe telefoane reale

- [ ] Două conturi partenere pe TEST, permisiunea de notificări acordată.
- [ ] A marchează perspectiva gata, cu aplicația lui B închisă (swipe din recente, nu *Force stop*): B primește notificarea.
- [ ] Modul discret: notificarea nu apare pe ecranul blocat.
- [ ] Comutatorul *Perspective gata* oprit: nu apare nimic.
- [ ] După deconectare, telefonul nu mai primește nimic.
- [ ] Orele de liniște: notificarea apare la sfârșitul lor.

FlutterFire FCM nu suportă Windows. Pe Windows folosește notificări locale toast; notificările repetitive nu sunt suportate și identitatea MSIX este recomandată.

## 8. Android release — necesar înainte de publicare

### 8.1 Alege canalul de distribuție

**Ales pentru V1 (2026-12-19, `docs/DECISIONS.md`):** GitHub Releases/direct APK. Google Play rămâne opțional, nu face parte din stack-ul gratuit.

- **GitHub Releases/direct APK:** fără cost recurent. Utilizatorii trebuie să permită instalarea din surse necunoscute și să actualizeze manual; publică suma de control și instrucțiuni clare.
- **Google Play:** cost one-time de US$25 și card. Conturile personale noi au nevoie de 12 testeri timp de 14 zile consecutive înainte de producție. Play oferă actualizări și vizibilitate, dar nu face parte din stack-ul gratuit.

### 8.2 Creează și protejează cheia de upload

Fă acest pas numai când buildul release este configurat. Păstrează keystore-ul în afara repository-ului și creează un backup securizat; pierderea sau compromiterea lui blochează administrarea sigură a aplicației.

Exemplu de comandă, cu nume și alias reale:

```powershell
keytool -genkey -v -keystore C:\SecureKeys\lovely-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias lovely-upload
```

Fă backup keystore-ului și parolelor în **două** locuri separate. Completează local `app/android/key.properties`:

```properties
storeFile=C:\\SecureKeys\\lovely-upload.jks
storePassword=<PAROLA_KEYSTORE>
keyAlias=lovely-upload
keyPassword=<PAROLA_CHEIE>
```

Nu publica acest fișier. Fără el, `flutter build apk --release` produce un APK **nesemnat**, care nu se poate instala.

Pentru workflow-ul `release` creează **înainte de primul tag** environment-ul `production` în GitHub → Settings → Environments:

1. **Required reviewers:** tu (owner). Fiecare release așteaptă aprobarea ta.
2. **Deployment branches and tags** → *Selected branches and tags* → regulă de tip **tag** `v*`.

Lasă *Prevent self-review* dezactivat (ești singurul reviewer). Workflow-ul se oprește dacă environment-ul lipsește sau nu are *Required reviewers*.

Protejează și tag-urile: Settings → Rules → Rulesets → **New tag ruleset**, *Enforcement* = Active, țintă `v*`, bifează **Restrict creations**, **Restrict updates** și **Restrict deletions**, cu *Repository admin* în *Bypass list*. Astfel un tag de release nu poate fi mutat sau șters de altcineva. Adaugă apoi, ca **environment secrets** în `production`:

| Secret | Valoare |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | keystore-ul codificat base64 |
| `ANDROID_KEYSTORE_PASSWORD` | parola keystore-ului |
| `ANDROID_KEY_ALIAS` | `lovely-upload` |
| `ANDROID_KEY_PASSWORD` | parola cheii |
| `ANDROID_SYMBOLS_PASSWORD` | parolă separată, lungă și aleatoare, pentru arhiva de simboluri |

Adaugă și **variabila** de repository (Settings → Secrets and variables → Actions → *Variables*) `ANDROID_SIGNER_SHA256`: amprenta SHA-256 a certificatului de upload, cu sau fără `:`. Workflow-ul verifică APK-ul semnat cu ea.

```powershell
keytool -list -v -keystore C:\SecureKeys\lovely-upload.jks -alias lovely-upload
gh variable set ANDROID_SIGNER_SHA256 --body "<SHA256>"
```

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes('C:\SecureKeys\lovely-upload.jks')) | gh secret set ANDROID_KEYSTORE_BASE64 --env production
```

Workflow-ul folosește pentru backend secretele de repository `SUPABASE_PROD_URL` și `SUPABASE_PROD_ANON_KEY`; lasă-le la nivel de repository, le folosește și `supabase-keepalive`.

Workflow-ul se oprește dacă lipsește un secret sau variabila. După fiecare release descarcă artefactul `lovely-android-symbols` (arhivă 7z criptată cu `ANDROID_SYMBOLS_PASSWORD`, expiră odată cu artefactele Actions) și păstrează-l privat: fără el nu poți citi stack trace-urile din acel build (`flutter symbolize`). Deoarece repository-ul este public, parola trebuie să fie generată aleator și păstrată în password manager.

**O singură dată:** un build semnat cu cheia de debug (de exemplu un release local mai vechi) nu poate fi actualizat cu APK-ul semnat cu cheia de upload. Buildurile de dinainte de #31 salvează exportul în spațiul privat al aplicației, unde nu îl poți deschide, deci **nu** dezinstala înainte de acești pași:

Toate comenzile se rulează din directorul `app/`. Dacă buildul nou nu se construiește, nu se instalează sau nu pornește, **nu dezinstala și nu șterge datele aplicației**.

1. Pe același PC care a semnat buildul vechi, construiește din codul actual un APK semnat tot cu cheia de debug: `flutter build apk --debug --dart-define-from-file=<fișier>`. `<fișier>` este o copie a fișierului `env` al buildului vechi, cu `"APP_ENV": "production"`: altfel buildul deschide baza de date separată de test și exportul iese gol. Nu te conecta în acest build.
2. Instalează-l **peste** cel vechi, fără dezinstalare: `adb install -r build/app/outputs/flutter-apk/app-debug.apk`. Dacă instalarea este refuzată, oprește-te și nu dezinstala.
3. În aplicație apasă **export** și alege în dialog un loc al tău (de exemplu Downloads sau Drive).
4. Copiază ZIP-ul pe alt dispozitiv (de exemplu PC-ul), deschide-l acolo și verifică jurnalul și fotografiile.
5. Exportul **nu** include conținutul ascuns pentru tine (de exemplu capsulele partenerului încă nedezvăluite), iar dezinstalarea îl șterge de pe telefon. Dacă vrei să-l păstrezi, nu dezinstala încă.
6. Abia apoi dezinstalează buildul vechi (dezinstalarea șterge datele locale) și instalează APK-ul nou.

Verifică că aplicația folosește application ID-ul final înainte de primul upload în Play Console sau de primul APK distribuit direct.

### 8.3 Play Console, dacă este ales

1. Creează acces de dezvoltator și aplicația în Play Console.
2. Completează fișa magazinului, politica de confidențialitate, Data safety și chestionarele cerute.
3. Încarcă un AAB semnat într-un track intern.
4. Testează cel puțin cele două conturi și restaurarea datelor pe dispozitive reale.
5. Promovează spre producție numai după rezolvarea erorilor și a testelor de confidențialitate.

## 9. Windows release — necesar înainte de distribuție

Distribuția V1 este un installer descărcabil din GitHub Releases (2026-12-19, `docs/DECISIONS.md`). Microsoft Store/MSIX rămâne opțional și nu este configurat.

### 9.1 Ce produce workflow-ul `release`

La un tag `vX.Y.Z` sau `vX.Y.Z-rc.N`, pus pe un commit din `main`, workflow-ul rulează verificările, construiește buildurile și, după aprobarea ta în environment-ul `production`, publică un GitHub Release cu `VarvaraEmi-<versiune>.<rulare>.apk`, `VarvaraEmi-Setup-<versiune>.<rulare>.exe` și `SHA256SUMS.txt`. Un tag `-rc.N` (de exemplu `v1.0.0-rc.1`) devine *pre-release*. `versionCode` Android se calculează din versiune, deci o versiune mai veche nu se instalează peste una mai nouă (`rc.1` < `rc.2` < finala).

Înainte de fiecare release:

- `version` din `app/pubspec.yaml` trebuie să fie egală cu numărul din tag (fără sufix);
- `CHANGELOG.md` trebuie să aibă secțiunea `## <versiune>` (fără sufix); textul ei devine notele release-ului.

```powershell
git tag v1.0.0-rc.1 <COMMIT>
git push origin v1.0.0-rc.1
gh run list --workflow release
```

Aprobă rularea în Actions (*Review deployments*). Nu muta și nu refolosi un tag publicat.

*Run workflow* (`gh workflow run release.yml --ref <branch>`) este doar un **dry run**: folosește o cheie Android de unică folosință și un backend fictiv, nu citește secretele, nu publică nimic și păstrează doar sumele de control.

Local (cu Inno Setup 6 instalat și `OPENSSL_ROOT_DIR` setat ca în `app/windows/setup-openssl.ps1`): `flutter build windows --release --dart-define-from-file=<fișier>`, apoi `./windows/installer/build-installer.ps1` din `app/`.

### Anunțul de versiune nouă (APK și installer)

Buildurile din workflow-ul `release` întreabă cel mult o dată pe zi care este ultimul GitHub Release și afișează un anunț cu link spre pagina lui. Aplicația nu descarcă și nu instalează nimic și nu trimite date despre utilizator (serverul vede doar adresa IP, ca la orice cerere web). Release-urile *pre-release* nu sunt anunțate.

- Funcționează cât timp repository-ul este public. Dacă devine privat, publică un `latest.json` public de forma `{"tag_name": "v1.2.0", "body": ""}` și setează variabilele Actions `UPDATE_FEED_URL` (adresa fișierului) și `UPDATE_PAGE_URL` (pagina de descărcare), ambele HTTPS, fără redirecționări pentru feed.
- Dacă o migrație strică versiunile vechi, adaugă în secțiunea din `CHANGELOG.md` a release-ului o linie `min-supported-version: 1.2.0`. Versiunile mai mici primesc un anunț care nu poate fi închis (aplicația rămâne utilizabilă, sincronizarea nu este blocată). Păstrează linia și în release-urile următoare.
- Un build pentru magazin (Play Store) sau unul local nu trebuie să primească `UPDATE_FEED_URL` și `UPDATE_PAGE_URL`: fără ele verificarea este oprită. Pe web este oprită mereu.

### 9.2 Installerul nu este semnat

Nu există certificat de semnare (unul cumpărat are cost), deci Windows SmartScreen afișează **„Windows protected your PC”** cu editor necunoscut. Continuarea se face din **More info → Run anyway**. Browserul poate marca și el descărcarea ca neobișnuită. Spune-i asta partenerului dinainte și verifică suma de control înainte de rulare:

```powershell
Get-FileHash .\VarvaraEmi-Setup-<versiune>.exe -Algorithm SHA256
```

Compară rezultatul cu linia fișierului din `SHA256SUMS.txt`.

Pe un PC cu **Smart App Control** activ, installerul nesemnat este blocat fără opțiunea „Run anyway”.

### 9.3 Instalare, actualizare, date

- Se instalează doar pentru utilizatorul curent, fără drepturi de administrator, în `%LOCALAPPDATA%\Programs\Varvara & Emi`.
- Actualizare: rulează installerul nou peste cel vechi. O versiune mai veche este refuzată.
- Date: baza de date criptată `Documents\lovely.sqlite` (buildurile de test folosesc separat `Documents\lovely-test.sqlite`); cheia și setările în `%APPDATA%\com.lovely\lovely_app`. Exporturile ZIP sunt în `Documents`.
- Dezinstalarea **nu** șterge aceste date. Pentru ștergere completă, fă întâi export, apoi șterge manual fișierele de mai sus, inclusiv baza de date de test `Documents\lovely-test.sqlite` și orice `Documents\lovely*.sqlite.keylost-*`.
- Installerul înregistrează schema `com.lovely.lovelyapp` pentru linkurile din emailurile Auth (`docs/DECISIONS.md`, 2026-12-25); dezinstalarea o șterge.

### 9.4 Checklist pe un Windows curat

- [ ] Descărcare din GitHub Release și verificarea sumei de control.
- [ ] Instalare (cu avertismentul SmartScreen), pornire din Start, iconul și numele sunt corecte.
- [ ] Autentificare.
- [ ] Export ZIP, deschis și verificat.
- [ ] Actualizare la versiunea următoare; datele rămân.
- [ ] Dezinstalare; aplicația dispare, datele rămân în locurile din §9.3.

## 10. Cloudflare Pages — hosting web opțional, nu backend

Cloudflare Pages găzduiește doar buildul static Flutter Web. Nu înlocuiește Supabase Auth, Postgres, Storage sau Realtime.

1. Creează un proiect Pages și conectează repository-ul sau încarcă un build preconstruit.
2. Free include 500 builduri/lună, limită de 20 minute per build, 100 proiecte/cont, 20.000 fișiere/deployment și 25 MiB/fișier. Nu este documentată o limită de bandwidth static; signup-ul fără card nu este confirmat explicit.
3. Recomandat: construiește `app/build/web` în GitHub Actions și publică artifactul cu Wrangler, ca să nu depinzi de instalarea Flutter în mediul Pages și să rămâi sub limita de 20 minute.
4. Configurează domeniul și HTTPS după ce buildul funcționează.
5. Nu pune `service_role` sau alte secrete în buildul web. Cheia publică Supabase poate fi inclusă numai după RLS testat.
6. Webul este opțional; Android și Windows rămân platformele V1.

## 11. Verificarea finală înainte de lansare

- [ ] Toate secretele sunt în afara Git și a buildurilor publice.
- [ ] CI trece pentru teste, Web, Android și Windows.
- [ ] Backup, export și restaurare sunt verificate cu date reale de test.
- [ ] RLS și Storage trec testele cu trei conturi.
- [ ] Proiectul Supabase Free nu este aproape de limitele de DB/Storage/Realtime și nu a fost pausat neintenționat.
- [ ] SMTP custom, confirmarea emailului și resetarea parolei funcționează pentru ambii parteneri.
- [ ] Cloudflare Pages publică buildul web în mai puțin de 20 de minute, dacă webul este inclus.
- [ ] Politica de confidențialitate și suportul sunt publicate pe domeniul ales.
- [ ] Iconul, numele, application ID-ul și versiunile sunt finale.
- [ ] APK/AAB și pachetul Windows sunt semnate și testate pe dispozitive curate.
- [ ] Nu s-a activat niciun plan plătit fără o decizie explicită în `docs/DECISIONS.md`.
