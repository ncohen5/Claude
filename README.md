# Claude Desktop Config Sync

Synchronise la configuration Claude Desktop (MCP servers) entre le portable et le bureau via **Git + OneDrive**.

## Comment ça marche

- `claude_desktop_config.json` : config de référence (versionnée dans Git)
- `install.ps1` : crée un **symlink** depuis `%APPDATA%\Claude\claude_desktop_config.json` vers `OneDrive - Guestify\Claude-Sync\claude_desktop_config.json`
- OneDrive synchronise automatiquement le fichier entre les deux machines

## Installation (sur chaque PC)

1. Cloner ce repo :
   ```powershell
   git clone https://github.com/ncohen5/Claude.git
   cd Claude
   ```

2. Exécuter le script **en tant qu'administrateur** :
   ```powershell
   .\install.ps1
   ```

3. Redémarrer Claude Desktop.

## Mettre à jour la config

Modifier `claude_desktop_config.json` dans le repo, puis :
```powershell
git add claude_desktop_config.json
git commit -m "update MCP config"
git push
```

Sur l'autre machine :
```powershell
git pull
.\install.ps1
```

Ou simplement modifier le fichier dans OneDrive — le symlink fait que les changements se propagent automatiquement.

## MCP Servers inclus

| Serveur | Description |
|---------|------------|
| filesystem | Accès au OneDrive |
| sqlite | Base de données Primus |
| fetch | Requêtes HTTP |
| google-workspace | Google Workspace (core) |
| git | Opérations Git |
| thinking | Réflexion séquentielle |
| memory | Mémoire persistante |
| tavily | Recherche web |
| odoo | Intégration Odoo/Intuis |
