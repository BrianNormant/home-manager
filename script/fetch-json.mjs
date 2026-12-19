// Récupère une URL JSON avec un UA navigateur : trois essais espacés de 5 s,
// et le fichier n'est écrit qu'après une réponse 200 au corps JSON valide.
// Nasdaq (Akamai) rejette le fingerprint de curl ; node passe.
import { writeFile } from "node:fs/promises";

const [url, out] = process.argv.slice(2);
const UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/145 Safari/537.36";

for (let essai = 1; essai <= 3; essai++) {
	try {
		const res = await fetch(url, {
			headers: { "User-Agent": UA, Accept: "application/json" },
			signal: AbortSignal.timeout(45_000),
		});
		if (!res.ok) throw new Error(`HTTP ${res.status}`);
		const texte = await res.text();
		JSON.parse(texte); // un corps tronqué ou une page d'erreur ne doit pas passer pour une donnée
		await writeFile(out, texte);
		process.exit(0);
	} catch (e) {
		console.error(`fetch-json essai ${essai}/3 : ${e.message}`);
		if (essai < 3) await new Promise((r) => setTimeout(r, 5_000));
		else process.exit(1);
	}
}