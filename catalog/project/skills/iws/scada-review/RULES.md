# iWS — Team Review Patterns
>
> Seeded from `.claude/skills/iws/merge-request/REVIEW-RULES.md` (345 MR-ova, Robert Sabo). Extended by `sync-rules`, koji od sad prati komentare i od `robert.sabo0` i od `mapatovic`.

<!-- sync-cursor: 2026-12-16 -->

---

## 1. Performanse i baza podataka

### N+1 query — najčešća zamerka

**Pravilo:** EF poziv unutar `foreach`/`for` → vrati na izmenu. Rešenje: jedan query, pa lookup u memoriji (HashSet, Dictionary).

### GetAll antipattern

**Pravilo:** Svaki `.ToList()` bez filtera na veliku tabelu je problem. Filter mora biti u SQL-u, ne u memoriji.

### Filter pre paginacije

**Pravilo:** Filter → Sort → Paginate. Nikad obratno.

### EF `.Include()` misuse

**Pravilo:** `.Include()` samo kada se navigacija koristi van query-ja. Za filter/join u LINQ-u — Include nije potreban.

### Native/raw SQL

**Pravilo:** Native queryji samo uz opravdan razlog (SQLite limitacije). ORM mora biti kompatibilan sa svim bazama.

**Opravdan izuzetak — optimizer hint samo za MySQL (IWS-12413):** `FromSqlRaw` koji samo zamenjuje izvor tabele hintom (npr. `SELECT * FROM iws_script IGNORE INDEX FOR ORDER BY (PRIMARY)`) je prihvatljiv kada:

- je uslovljen sa `DBHelper.IsMySQL(...)`, a ostali provideri dobijaju običan `DbSet`;
- filter, projekcija, sort i paging ostaju u LINQ-u (raw SQL ne sadrži uslove ni parametre);
- MR nosi dokaz pre/posle (`EXPLAIN`/`ANALYZE` sa produkcije ili seed-a sličnog obima);
- je razlog dokumentovan u ADR-u ili kratkom komentaru iznad metode.

Hint bez dokaza iz plana izvršavanja, ili raw SQL koji nosi celu logiku upita → i dalje "Native SQL bez razloga". `IGNORE INDEX` ima prednost nad `FORCE INDEX(<ime>)` jer ne puca kad se indeks preimenuje.

### AsNoTracking

**Pravilo:** Za read-only operacije uvek `AsNoTracking()`.

### Kolacija — filter iz SQL-a u memoriju menja poređenje

**Pravilo:** MariaDB/MySQL kolacije (`_ci`) porede stringove bez obzira na velika/mala slova (i akcente). Kad se filter (`EndsWith`, `==`, `Contains`) premesti iz SQL-a u memoriju, poređenje mora da odgovara kolaciji: `StringComparison.OrdinalIgnoreCase`, ne podrazumevani `string.EndsWith(string)`. Ne oslanjati se na pretpostavku o kolaciji produkcijske baze; kad je bitno, suziti u SQL-u pa proveriti u C#-u eksplicitnim poređenjem. (!1552 blocker, !1632)

### Detekcija DB providera

**Pravilo:** Provider se proverava preko `DBHelper.IsMySQL/IsSQLite(dbContext.Database.ProviderName)`, nikad zakucanim imenom ni negacijom (`!IsSqlite` → "MySQL" tretira svaki budući provider kao MySQL). Bez flagova i grana za providere koje ne podržavamo (npr. Postgres). (!1369)

---

## 2. Arhitektura i dizajn

### DAO klase — deprecated

**Pravilo:** DAO klase su deprecated. Koristiti `ReadUnitOfWork` / `UnitOfWork` pattern.

### UnitOfWork pravila

**Pravila:**

1. Jedan UoW po requestu.
2. `.Complete()` se poziva nakon poziva unutrašnje metode, nikad unutar nje.
3. Nikad novi UoW unutar postojećeg.

### Read-only operacije — `ReadUnitOfWork`, ne `UnitOfWork`

**Pravilo:** Za read-only operacije (GET, provere postojanja, itd.) uvek koristiti `ReadUnitOfWork`, nikad obični `UnitOfWork` — write `UnitOfWork` drži write konekciju zauzetu bez razloga. `ReadUnitOfWork`/`UnitOfWork` moraju uvek biti u `using` bloku — bez toga, u async kontekstu ako `await` baci exception pre dispose-a, ostaje connection/memory leak.

### WorkRequest — terminalni status (`FINISHED`/`ERROR`) mora biti poslednji update

**Pravilo:** `FINISHED` i `ERROR` su terminalna stanja — FE prestaje da sluša dalje update-e nakon njih, i prelaz iz `FINISHED` u bilo koje drugo stanje nije dozvoljen. Poziv koji postavlja status na `FINISHED` ili `ERROR` mora biti poslednja stvar u servisnoj metodi, nakon svega što može baciti exception (npr. nakon `uow.Complete()`, ne pre njega). `InProgress` status, obrnuto, treba postaviti što pre, na početku metode.

### Duplicate/copy-paste kod

**Pravilo:** Copy-paste od 3+ linija → izdvoji u zajedničku metodu/klasu.

### Controller ne poziva bazu direktno

**Pravilo:** Controller → Service → Repository/EF. Bez preskakanja slojeva.

### Vidljivost metoda

**Pravilo:** Minimalna vidljivost. Interno → `private`. Za testove → `internal` + `[InternalsVisibleTo]`.

### Imenovanje (C# konvencija + semantika)

**Pravilo:** Ime metode = primarna funkcija. C# PascalCase za metode/klase, camelCase za lokalne varijable.

### Mikroservisna podrška mora biti kompletna

**Pravilo:** Svaka izmena koja ima Kafka/microservice implikacije mora ih tretirati (npr. `Old name` propagacija, ponašanje pri 2+ instance mikroservisa).

### Custom IoC

**Pravilo:** Projekat koristi sopstveni IoC kontejner, ne standardni ASP.NET Core DI registration pattern iz globalnih pravila — proveri registraciju servisa kroz postojeći custom IoC mehanizam pre nego što predložiš `services.AddScoped<>()` stil.

- Zavisnosti se resolve-uju kroz property getter (`IwsIoC.Resolve<...>()`) po pozivu, ne u konstruktoru. ASP.NET Core kontroleri se instanciraju po requestu, pa resolve u konstruktoru resolve-uje sve servise a treba jedan, a testovi sa mock-ovima dobiju zastarelu instancu.
- Bez constructor injection-a servisa i bez prosleđivanja servisa pri registraciji.
- Ne mešati `IwsIoC` sa ASP.NET Core DI (`AddSingleton` i sl. u `Startup`-u): registracije ostaju na jednom mestu. Prelazak na ASP.NET Core DI je zasebna diskusija, ne deo feature MR-a.

(!1503, !1513, !1582)

### Config se čita jednom, pri inicijalizaciji

**Pravilo:** Servis ili metoda ne čita `AppConfig` direktno. Konfiguracija se pročita jednom pri registraciji/inicijalizaciji (npr. settings record) i prosledi servisu, koji je čita iz svog stanja. Isto važi za sve što se ne menja u runtime-u (resolve DB konteksta, factory-ji) na hot pathu: pripremiti jednom, ne na svaki poziv. Obavezni parametar ne dobija default samo da bi se izbeglo menjanje call site-ova. (!1692, !1582, !1506)

### Cache nije jedini izvor podataka

**Pravilo:** Polje ne sme postojati samo u cache-u, a ne i u bazi: na prvo osvežavanje iz baze se gubi. Pri izmeni: prvo invalidirati cache, pa upisati u bazu (neuspeh u bazi → greška korisniku, sledeće čitanje vuče ispravno stanje iz baze). Neuspeh upisa u cache (Redis) ne sme biti tih ako tok posle njega zavisi od te vrednosti. (!1513, !1632)

### Najnoviji obrazac u repou

**Pravilo:** Novi servis, cache, factory ili registracija prati najnoviji sličan feature u repou (npr. Passkey, UnrecognizedLogin: feature folder, `static Create`, `MemoryCache` + lock), ne stariji kod niti sopstveni oblik. Reviewer traži taj precedent (`git log` po sličnim fajlovima) i navodi ga u komentaru. Interfejs i factory klasa sa jednom implementacijom, public konstruktor umesto static factory metode, ručno pisan expiry umesto `MemoryCache` i varijanta inicijalizacije po modulu umesto jedne factory → traži izmenu. (!1774, !1805)

---

## 3. Logovanje

### `Console.WriteLine` — nikad u produkcijskom kodu

**Pravilo:** Svaki `Console.WriteLine` → `log.Info` ili `log.Debug`.

### `log.Info` vs `log.Debug` na hot pathu

**Pravilo:** Dijagnostički logovi na svakom eventu/poruci → `log.Debug`. `log.Info` za životne cikluse (start/stop/greška).

### Bez tihog gutanja grešaka

**Pravilo:** Svaki neuspeh i svaki odbačen zapis se loguje, bez semplovanja ("svaki 100-ti"). `if (x == null) continue` bez loga, ili slanje `null` dalje (npr. na Kafku), nije prihvatljivo. Poruka greške imenuje entitet o kom je reč (uređaj, `AuditLog` method + emplId, ...) — 50 identičnih linija bez imena se ne mogu obraditi. (!1506, !1552, !1369, !1770)

---

## 4. Testiranje

### Bugovi = Test-Driven

**Pravilo:** Svaki bugfix mora imati test koji dokazuje da bug postoji i da je popravljen.

### Nedostatak testova — vraća MR

**Pravilo:** MR bez testova za novu funkcionalnost → vraća na izmenu.

### Nivo testova

**Pravilo:** Unit (bez baze) → Service → Controller → Integration. Svaki ima svoju svrhu.

### Kvalitet assertion-a

**Pravilo:** Assertion ne sme sadržavati logiku. Zakucane vrednosti, ne filter iz inicijalizatora.

### Edge cases

**Pravilo:** Happy path + negative case + cross-project isolation.

### Izolacija testova

**Pravilo:** Test koji menja globalno stanje (`IwsIoC` registraciju, `AppConfigBase` vrednost) vraća originalnu vrednost u `[TestCleanup]`, i kad test padne. Ne uvoditi mock-ovane servise u test projekte koji servise ne mock-uju. Test podaci postavljeni preko EF-a se proveravaju pre asserta. (!1692, !1513)

---

## 5. Git i konfiguracija

### Konfige ne commitovati

**Pravilo:** Config fajlovi sa deployment vrednostima (IP, GUID, credentiali) se ne commituju. Samo placeholder/default.

Revert ne briše secret iz git istorije (ni squash, GitLab čuva push-ovane commit-e): commit-ovan token se smatra kompromitovanim i rotira se, a novi ide samo kao secret. Isto važi za seed podatke: bez live sesija, GUID-ova i tokena iz QA/prod baze u CSV-ovima. Commit-ovane test vrednosti (npr. pragovi za ručni QA) ne ostaju u config-u. (!1651, !1369, !1582)

### Config ključ sa default-om ne ide u lokalne config fajlove

**Pravilo:** Novi config ključ koji ima default u kodu ne dodaje se u lokalne `.config` fajlove (`IwsAspNetCoreWebApi.config`, `WebAndSocketServerCore.config`). U njih ide samo ključ bez default-a. (!1805)

### Migracije samo nakon merge-a u develop

**Pravilo:** DB migracija se ne nalazi u MR-u. Kreira se lokalno nakon merge-a u develop.

**Napomena:** Migracija sme privremeno postojati u MR-u kao **zaseban commit** radi testiranja (da saradnici mogu da migriraju svoju lokalnu bazu i testiraju izmenu), ali se **revertuje pre spajanja** u develop granu — finalna migracija se generiše tek nakon merge-a.

### MR naslov mora sadržavati Jira ID

**Pravilo:** Format: `#IWS-XXXXX opis`. Bez Jira ID-a → traži ispravku.

### Obim MR-a

**Pravilo:** MR sadrži samo ono što task traži. Beleške za učenje, odgovori na review, PRD-ovi i drugi fajlovi van taska idu van MR-a. Nalaz van obima postaje follow-up tiket u Jiri; PRD u repou samo kad je odluka odložena. Opis MR-a mora da odgovara diff-u (stavke koje su uklonjene iz koda se brišu iz opisa). (!1582, !1704)

---

## 6. REST API konvencije

### HTTP metode

**Pravilo:** Download/read → GET. Insert → POST. Update → PUT/PATCH. Delete → DELETE.

### URL konvencije

**Pravilo:** `/api/resource-name`, bez glagola, mala slova, crtice.

### Response shape — bez success/error wrapper-a

**Pravilo:** Ne vraćamo `{ success: true/false, error: null }` envelope kada status kod već nosi tu informaciju (npr. 200). Vraćamo direktno resurs (npr. `workRequest.id`), a greške idu kroz `ProblemDetails` (RFC 7807) sa odgovarajućim statusom.

### Migracija legacy → v2 (ASP.NET Core)

**Pravilo:** v2 endpoint čuva ponašanje originala osim tamo gde je odstupanje svesno i navedeno u MR-u:

- ista auth šema kao legacy (Spec Hash ≠ `LoginAuthenticationSchemeName`);
- async akcija sa `CancellationToken`, bez `GetAwaiter().GetResult()` nad async servisom;
- podrazumevane vrednosti i obaveznost parametara (odsutan/neparsabilan query parametar);
- svaki endpoint obeležen `Obsolete` u legacy-ju ima svoj v2 parnjak;
- bez duplih non-v2 ruta za nove kontrolere — samo `v2`;
- paging i drugi parametri izvučeni ručno moraju biti vidljivi u Swagger-u;
- dual-route testovi (`[DataRow]` legacy + `v2`) potvrđuju isto ponašanje.

(!1503, !1449)

---

## 7. Ostalo

### DateTime — `DateTime.Now`, ne `DateTime.UtcNow`

**Pravilo:** Ovaj projekat koristi `DateTime.Now`. Ne `DateTime.UtcNow`. (Napomena: ovo je projektno pravilo koje eksplicitno overrideuje generički globalni C# savet.)

**Izuzetak:** gde postojeća kolona ili domen već čuva vreme u UTC-u (npr. login IP tracking, !1651), novi kod prati tu kolonu, ne meša zone. Ne uvoditi `UtcNow` u novi domen bez takvog razloga.

### Thread-safety — volatile + double-checked locking

**Pravilo:** Lazy init u multithreaded contextu → `volatile` + double-check lock ili `Lazy<T>`.

### Project scope / izolacija

**Pravilo:** Svaki API mora biti filtriran po projectId. Cross-project pristup = sigurnosni propust.

### Javni Swagger — ne otkrivati interne mehanizme

**Pravilo:** Public Swagger po defaultu prikazuje samo eksplicitno anotirano. Anonimni endpointi koji otkrivaju bezbednosne mehanizme (decoy, availability, ...) i interni entiteti ne idu u produkcijski Swagger dokument (`[SwaggerExcludeFromPublic]` ili ne-public ruta). `SwaggerInclude` na entitet samo ako ga referencira javni API. (!1506, !1692)

### Backward compatibility

**Pravilo:** Svaka izmena postojeće logike mora biti popraćena potvrdom da je backward compatibility sačuvana.

### Poruke grešaka

**Pravilo:** `ErrorMessageKey` sa placeholderom (npr. ime polja) mora dobiti vrednost. Greška koja ide u log ili ruši startup nosi specifičnu poruku, ne generičku iz prevoda; korisnik dobija ključ koji opisuje stvarni uzrok, ne `InvalidRequestBody`. (!1503, !1692)

### Encoding artefakti u tekstu

**Pravilo:** Karakteri poput pogrešno enkodiranog em/en dash-a ili strelica koji se pojave u komentarima/porukama/JSON opisima (često iz copy-paste ili AI-generisanog teksta) moraju se ispraviti pre merge-a — čist ASCII/UTF-8 tekst.

### AI-review nalazi — verifikuj pre primene, ne ignoriši

**Pravilo:** Ako AI alat (Copilot/Claude/ChatGPT i sl.) ostavi nalaz na MR-u, on mora biti eksplicitno adresiran — ili primenjen, ili prokomentarisan zašto se odbacuje, nikad tiho ignorisan. Istovremeno, AI predlozi se ne primenjuju slepo — proveriti da li AI razume postojeću konvenciju/kontekst pre nego što se predlog primeni (AI zna da pogrešno savetuje, npr. koji tip UnitOfWork-a koristiti).

---

## 8. Prioritet zamerki

| Prioritet | Kategorija | Akcija |
| ----------- | ------------ | -------- |
| 🔴 Kritično | N+1 query, GetAll na velikim tabelama | Vraća na izmenu |
| 🔴 Kritično | Cross-project izolacija | Vraća na izmenu |
| 🔴 Kritično | Bug bez testa | Vraća na izmenu |
| 🔴 Kritično | DAO klase u novom kodu | Vraća na izmenu |
| 🔴 Kritično | Config commitovan sa deployment vrednostima | Vraća na izmenu |
| 🔴 Kritično | Custom IoC zaobiđen / pogrešan DI stil | Vraća na izmenu |
| 🔴 Kritično | Interni/bezbednosni mehanizam u javnom Swagger-u | Vraća na izmenu |
| 🔴 Kritično | Secret u git istoriji bez rotacije | Vraća na izmenu |
| 🟠 Visoko | Native SQL bez razloga | Vraća na izmenu |
| 🟠 Visoko | Console.WriteLine u produkciji | Vraća na izmenu |
| 🟠 Visoko | Filter poslije paginacije | Vraća na izmenu |
| 🟠 Visoko | Migracija u MR-u | Vraća na izmenu |
| 🟠 Visoko | In-memory poređenje ne prati kolaciju baze | Vraća na izmenu |
| 🟠 Visoko | Podatak samo u cache-u / pogrešan redosled cache–DB | Vraća na izmenu |
| 🟠 Visoko | v2 migracija menja auth šemu/ponašanje bez obrazloženja | Vraća na izmenu |
| 🟡 Srednje | Nedostatak testova za novu funkcionalnost | Traži dodavanje |
| 🟡 Srednje | log.Info na hot pathu | Traži izmenu |
| 🟡 Srednje | UoW.Complete() na krivom mjestu | Traži izmenu |
| 🟡 Srednje | HTTP metoda nije odgovarajuća | Traži izmenu |
| 🟡 Srednje | Copy-paste kod | Traži refaktoring |
| 🟡 Srednje | `UnitOfWork` umesto `ReadUnitOfWork` za read-only | Traži izmenu |
| 🟡 Srednje | WorkRequest terminalni status pre svih throw-ova | Traži izmenu |
| 🟡 Srednje | AI-review nalazi neadresirani | Traži izmenu |
| 🟡 Srednje | Config čitan u servisu umesto pri inicijalizaciji | Traži izmenu |
| 🟡 Srednje | Tiho gutanje greške / log bez identifikacije | Traži izmenu |
| 🟡 Srednje | Test ne vraća globalno stanje | Traži izmenu |
| 🟡 Srednje | Provider po imenu/negaciji, flag za nepodržan provider | Traži izmenu |
| 🟢 Manje | Imenovanje metoda/klasa | Komentariše |
| 🟢 Manje | log.Debug vs log.Info | Komentariše |
| 🟢 Manje | Vidljivost metoda (public/private) | Komentariše |
| 🟢 Manje | MR naslov bez Jira ID-a | Uvek traži ispravku |
| 🟢 Manje | REST success/error wrapper kad status kod već nosi info | Komentariše |
| 🟢 Manje | Encoding artefakti u tekstu | Komentariše |
| 🟢 Manje | Fajlovi van obima u MR-u / opis ne odgovara diff-u | Traži izmenu |
| 🟢 Manje | ErrorMessageKey bez placeholder vrednosti / generička poruka | Komentariše |

---

## 9. Stil komunikacije

- Direktan i koncizan. Daje primer rešenja.
- Pita pitanjem kada je nešto principijelno loše.
- Sigurnosna rupa ili arhitekturalni propust → vraća u draft odmah.
- Pohvaljuje kada je urađeno dobro.

### Format komentara — plain text, bez emoji/boja

**Pravilo:** MR komentar se objavljuje kao plain text, markdown-formatiran po
GitLab konvenciji. Nema emoji indikatora ni boja za prioritet/severity u samom
komentaru — 🔴/🟠/🟡/🟢 iz Sekcije 8 su interna klasifikacija za trijažu findinga
unutar skill-a, ne deo teksta koji ide na GitLab.

Svaki naziv promenljive, metode, klase, fajla ili drugi code-reference termin
pomenut u rečenici ide u inline `code` formatu (npr. "`workRequest.Status`
mora biti postavljen posle `uow.Complete()`"), nikad go tekst.

Code snippet u fenced bloku (```csharp, ```typescript, ...) ide u komentar
samo ako je neophodan za razumevanje nalaza — konkretna izmena koju treba
primeniti, ili isečak pronađen tokom `/research`. Predloženi snippet prati
postojeću konvenciju projekta (ostatak RULES.md, `~/.claude/docs/*.md`) i,
gde je primenljivo, best practice iz `DOTNET-BEST-PRACTICES.md` — ne generički
stil koji ignoriše kako ovaj kod inače izgleda.

### Jezik komentara — srpski

**Pravilo:** MR komentari koji se objavljuju na GitLab-u idu na srpskom jeziku,
bez obzira na opšte pravilo da "shared artifacts" (PRD, RFC, MR opisi i sl.)
idu na engleskom — GitLab review komentar je izuzetak od tog pravila u ovom
repou. Ne prevodi se: nazivi jezika/framework-a i njihovi API pojmovi (`async`,
`IEnumerable`, `foreach`) i InViewWebScada-specifični termini (`WorkRequest`,
`ReadUnitOfWork`, `ProjectId`, imena servisa/klasa iz koda). Sve ostalo —
objašnjenje, obrazloženje, poziv na akciju — ide na srpskom.

## 9a. Nesigurnost → eskalacija na `/research`

**Pravilo:** Ako agent nije 100% siguran u tačnost nalaza (API ponašanje, EF Core
specifičnost/verzija, ponašanje biblioteke, Jira spec detalj, itd.), obavezno
pokreće `/research` pre nego što ostavi komentar. Nagađanje ili generičko
"best practice" tvrđenje bez provere nije prihvatljivo — posebno jer je danas
većina koda AI-generisana, review mora biti stvarna verifikacija, ne formalnost.

Ako `/research` pronađe kod, konfiguraciju ili dokumentacioni isečak koji čini
nalaz jasnijim ili ga potvrđuje/obara, taj isečak se **copy-paste-uje direktno**
u komentar (ne parafrazira) — komentar mora biti razumljiv i proverljiv sam za
sebe, bez da čitalac mora da veruje agentu na reč.

---

## 10. Sync log

<!-- svaki sync dodaje red ovde: | datum | broj novih MR-ova pregledanih | broj dodatih/izmenjenih pravila | -->

| Datum | Novih MR-ova | Izmena pravila |
|-------|-------------|-----------------|
| 2026-08-08 | 239 (merged, poslednjih 90 dana) | 5 novih pravila (ReadUnitOfWork za read-only, WorkRequest terminalni status, REST response bez wrapper-a, encoding artefakti, AI-review triage) + 1 napomena (migracija privremeno u MR-u) |
| 2026-12-16 | 278 (merged od 2026-08-08; 240 reviewer komentara) | 10 novih pravila (kolacija, detekcija providera, config pri inicijalizaciji, cache vs baza, tiho gutanje grešaka, izolacija testova, obim MR-a, v2 migracija, javni Swagger, poruke grešaka) + 3 proširenja (Custom IoC getter resolve, secret u istoriji, `DateTime` UTC izuzetak) |
