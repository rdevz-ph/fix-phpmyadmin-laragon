# phpMyAdmin Blowfish Secret Auto Fix (Laragon)

This script automatically fixes the phpMyAdmin warning:

> "The configuration file needs a valid key for cookie encryption"
![phpMyAdmin Warning](./screenshot.png)

It will:
- Generate a secure 32-character `blowfish_secret`
- Update `config.inc.php`
- Create a backup before modifying
- Save the file safely (no BOM issues)

---

## Requirements

- Windows
- Laragon
- PowerShell

---

## Quick Run (No Install)

```powershell
irm https://raw.githubusercontent.com/rdevz-ph/fix-phpmyadmin-laragon/main/fix-phpmyadmin.ps1 | iex
```

> [!NOTE]
> This command downloads and executes the script directly from the repository.  
> You may review the script before running if you prefer.

---

## Notes

- A backup file is created:
```
config.inc.php.bak
```

- If anything breaks, restore it:
```powershell
Copy-Item "config.inc.php.bak" "config.inc.php" -Force
```

---

## Purpose

Fixes phpMyAdmin encryption key warnings without manual editing.

---

## License

This project is licensed under the MIT License. See the [LICENSE](./LICENSE) file for details.
