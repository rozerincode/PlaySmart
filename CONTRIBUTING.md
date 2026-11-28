# Katkı Rehberi

## İlk kurulum (Alperen için)

```bash
git clone https://github.com/rozerincode/PlaySmart.git
cd PlaySmart
flutter pub get
claude          # Claude Code, CLAUDE.md dosyasını otomatik okur
```

## Günlük akış

```bash
git checkout main
git pull
git checkout -b feature/<isim>-<konu>
# ... çalış, commit et ...
dart format .
flutter analyze
flutter test
git push -u origin feature/<isim>-<konu>
gh pr create --base main --fill
```

## Kurallar

- `main`'e doğrudan push yok; her değişiklik PR ile gelir.
- PR'ları **Alperen** merge eder. Rozerin PR açar, Alperen inceleyip merge eder.
  Alperen'in kendi PR'larına Rozerin göz atar, ardından Alperen merge eder.
- Merge yöntemi: **Squash and merge** (main geçmişi temiz kalır).
- Commit biçimi: `feat(kapsam): açıklama`, `fix(...)`, `test(...)`, `docs(...)`, `chore(...)`.
- Görev alanları için `docs/GOREV_DAGILIMI.md` dosyasına bak; başkasının dosyasını değiştirmeden önce haber ver.
