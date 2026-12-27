# Banner source

`brand/banner.png` and `brand/banner.gif` are drawn from what `psql` prints after
loading `init.sql`. To rebuild them, from the repository's root:

```bash
bash brand/source/build.sh
```

It needs [Flox](https://flox.dev), Node.js, ffmpeg and a headless Chrome. It finds the one
`npx playwright install chromium-headless-shell` installs; set `CHROME` to use another.
The PostgreSQL it starts is a throwaway that listens on 127.0.0.1 only.

The window shows each table's name and column list. Default values and the
sections below the columns are left out.

The Geist Mono and Libre Franklin fonts in `assets/` are under the SIL Open Font License, in
`assets/OFL.txt` and `assets/LibreFranklin-OFL.txt`.
