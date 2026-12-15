# Lovely — pași de configurare pentru owner

Acest document conține doar acțiunile care necesită conturi, credențiale, decizii de produs sau acces la servicii externe. Pașii sunt separați în „acum” și „mai târziu”, ca să nu configurezi servicii înainte ca aplicația să fie pregătită pentru ele.

## Reguli pentru secrete

- Nu publica parole, chei private, `service_role`, parole de keystore sau certificate în chat, Git, capturi de ecran sau tickete.
- Păstrează credențialele într-un password manager.
- Cheia publică Supabase (`anon`/`publishable`) poate ajunge în aplicație numai după ce RLS este implementat și testat. Cheia `service_role` nu intră niciodată în aplicația Flutter sau în repository.
- Fișierele `.env`, `key.properties`, `*.jks` și `*.keystore` sunt deja ignorate de Git. Verifică totuși `git status` înainte de fiecare commit.
- Nu presupunem criptare end-to-end în V1. Comunicarea va folosi TLS, acces controlat prin RLS și storage privat.

## 1. GitHub — necesar acum pentru push

Checkout-ul local nu are un remote Git configurat, iar GitHub CLI nu este autentificat. Commiturile locale funcționează, dar pushul este blocat până la finalizarea acestor pași.

### 1.1 Creează repository-ul

1. Deschide GitHub și creează un repository **privat**, de exemplu `LovelyApp`.
2. Nu inițializa repository-ul cu README, `.gitignore` sau licență; repository-ul local are deja istoric.
3. Copiază URL-ul HTTPS sau SSH al repository-ului.

### 1.2 Autentifică-te și configurează remote-ul

Pentru HTTPS + GitHub CLI, rulează:

```powershell
gh auth login
```

Din directorul `D:\GithubRepositories\LovelyApp`, adaugă remote-ul cu URL-ul real:

```powershell
git remote add origin https://github.com/<OWNER>/<REPO>.git
git remote -v
```

Pentru SSH, folosește în schimb URL-ul `git@github.com:<OWNER>/<REPO>.git` și cheia SSH asociată contului tău.

### 1.3 Publică branch-ul curent

```powershell
git push -u origin chore/app-design
```

După review, branch-ul poate fi integrat în `main` printr-un pull request. Nu forța push peste istoricul altcuiva.

## 2. Decizii de produs — necesare înainte de integrarea backend

Notează răspunsurile în `docs/DECISIONS.md` sau transmite-le pentru implementare:

- [ ] Numele final al aplicației; acum este titlul de lucru **Lovely**.
- [ ] Metoda de autentificare: recomandat inițial email + parolă; opțional magic link/OTP ulterior.
- [ ] Regiunea Supabase, apropiată de cei doi utilizatori principali.
- [ ] Planul Supabase: free este suficient pentru dezvoltare; billing poate fi necesar pentru limite și producție.
- [ ] Application ID Android unic, de exemplu `app.lovely.android`; valoarea generată `com.example.lovely_app` nu trebuie folosită pentru publicare.
- [ ] Domeniu, URL de suport și adresă de email pentru paginile de confidențialitate și suport.
- [ ] Icon și identitate vizuală finale.

## 3. Supabase — creează proiectul acum, nu aplica schema draft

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

### 3.3 Nu executa încă `supabase/schema.sql`

Fișierul actual este un **draft**, nu o migrație pregătită pentru producție. Înainte de aplicare trebuie finalizate modelul canonic, politicile pentru capsule sigilate, vizibilitatea media, invitațiile și limita de exact doi membri.

Nu aplica schema actuală peste un proiect cu date reale. Când migrația este finalizată:

1. Fă un backup sau un snapshot al proiectului.
2. Aplică migrația mai întâi într-un proiect Supabase separat de test.
3. Rulează testele cu două conturi și verifică politicile RLS.
4. Abia apoi aplică aceeași migrație versionată în proiectul de producție.

## 4. Autentificare și email — configurează când începe integrarea Auth

1. În Supabase, deschide **Authentication → Providers** și activează metoda aleasă.
2. Pentru dezvoltare, folosește două adrese de email la care ai acces: una pentru fiecare partener.
3. Pentru producție, lasă confirmarea emailului activată și configurează un SMTP propriu; serviciul email implicit are limite și nu este suficient pentru lansare.
4. Configurează **Site URL** numai după alegerea domeniului.
5. Adaugă redirect URL-urile aplicației numai după implementarea deep-link-ului Android/Windows. Schema propusă trebuie decisă și înregistrată în platforme înainte de configurarea dashboardului.
6. Testează crearea contului, confirmarea, login/logout și resetarea parolei pentru ambele conturi.

Nu dezactiva confirmarea emailului în producție doar pentru a scurta testarea.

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

Exportul actual include doar fotografiile locale demo. Descărcarea originalelor cloud va fi adăugată după Storage și sync.

## 7. Notificări — necesar numai pentru notificări remote

Notificările locale programate și notificările trimise de un server sunt etape diferite. Firebase Cloud Messaging nu este configurat în aplicație acum.

Dacă alegi notificări remote:

1. Creează un proiect Firebase și înregistrează aplicația Android cu application ID-ul final.
2. Descarcă `google-services.json` după ce integrarea Firebase este adăugată; nu folosi un fișier din alt proiect.
3. Configurează cheile/serverul necesar pentru trimitere; cheile administrative nu ajung în aplicație.
4. Decide textul discret implicit: „Something is waiting for you in Lovely”, fără nume, fotografii sau conținut al notelor.
5. Alege fusul orar, orele de liniște și comportamentul la repornirea dispozitivului.
6. Testează pe dispozitive Android reale permisiunea, bateria optimizată, fusul orar și redeschiderea capsulelor.

## 8. Android release — necesar înainte de publicare

### 8.1 Creează și protejează cheia de upload

Fă acest pas numai când buildul release este configurat. Păstrează keystore-ul în afara repository-ului și creează un backup securizat; pierderea sau compromiterea lui blochează administrarea sigură a aplicației.

Exemplu de comandă, cu nume și alias reale:

```powershell
keytool -genkey -v -keystore C:\SecureKeys\lovely-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias lovely-upload
```

Completează local `app/android/key.properties` când configurația Gradle release este implementată:

```properties
storeFile=C:\\SecureKeys\\lovely-upload.jks
storePassword=<PAROLA_KEYSTORE>
keyAlias=lovely-upload
keyPassword=<PAROLA_CHEIE>
```

Nu publica acest fișier. Verifică că aplicația folosește application ID-ul final înainte de primul upload în Play Console.

### 8.2 Play Console

1. Creează acces de dezvoltator și aplicația în Play Console.
2. Completează fișa magazinului, politica de confidențialitate, Data safety și chestionarele cerute.
3. Încarcă un AAB semnat într-un track intern.
4. Testează cel puțin cele două conturi și restaurarea datelor pe dispozitive reale.
5. Promovează spre producție numai după rezolvarea erorilor și a testelor de confidențialitate.

## 9. Windows release — necesar înainte de distribuție

1. Decide distribuția: Microsoft Store/MSIX sau installer descărcabil.
2. Obține certificatul de semnare potrivit; nu folosi un certificat personal partajat.
3. Configurează numele final, publisher-ul, iconul și versiunea.
4. Semnează pachetul în procesul release, fără a comite certificatul sau parola.
5. Testează instalarea pe un Windows curat, exportul ZIP, actualizarea și dezinstalarea.

## 10. Verificarea finală înainte de lansare

- [ ] Toate secretele sunt în afara Git și a buildurilor publice.
- [ ] CI trece pentru teste, Web, Android și Windows.
- [ ] Backup, export și restaurare sunt verificate cu date reale de test.
- [ ] RLS și Storage trec testele cu trei conturi.
- [ ] Politica de confidențialitate și suportul sunt publicate pe domeniul ales.
- [ ] Iconul, numele, application ID-ul și versiunile sunt finale.
- [ ] APK/AAB și pachetul Windows sunt semnate și testate pe dispozitive curate.
