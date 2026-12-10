# TapCode Agents : installation

Ce dépôt contient seulement la version prête à installer de TapCode Agents. L'abonnement se prend sur [tapcode.fr](https://tapcode.fr).

## Installer en 3 étapes

1. **Copie ta ligne d'installation.** Elle t'est donnée sur tapcode.fr juste après ton paiement, avec ta clé de licence dedans.
2. **Colle-la et appuie sur Entrée.**
   - Mac : ouvre l'app Terminal (⌘ Espace, tape « Terminal », Entrée), colle (⌘ V), puis Entrée.
   - PC : clic droit sur le bouton Démarrer, puis « Terminal » ou « Windows PowerShell », colle (Ctrl + V), puis Entrée.

   Tu n'as besoin ni de mot de passe ni de droit d'administrateur. L'appli s'ouvre toute seule à la fin.
3. **Connecte ton agent IA.** Dans l'appli, clique sur « Se connecter », puis connecte-toi dans la page qui s'ouvre.

## Mettre à jour

Recolle la même ligne. Tes employés, tes routines et ta mémoire sont gardés.

## Ce que fait la ligne

- Elle installe Node.js dans ton dossier personnel s'il manque. C'est la version officielle, et son empreinte est vérifiée.
- Elle télécharge `tapcode-agents.zip` depuis ce dépôt et vérifie son empreinte (`tapcode-agents.zip.sha256`).
- Elle installe l'appli dans ton dossier personnel, enregistre ta clé et crée le raccourci.

Rien n'est installé ailleurs que dans ton dossier personnel.
