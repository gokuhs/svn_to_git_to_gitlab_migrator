# ENGLISH - SVN to Self-Hosted GitLab Migration Toolkit

This repository contains a set of powerful Bash scripts to fully automate the migration from a multi-repository SVN setup to a self-hosted GitLab instance.

The process is split into two distinct, robust scripts: one for the local SVN-to-Git conversion, and another for provisioning those repositories on your GitLab server via its API.

## Prerequisites

These scripts are designed for a Linux environment and have been tested on **Debian**. Before you begin, you'll need a few essential command-line tools.

```bash
# Install Git, the git-svn helper, Subversion (for svn list), and curl (for API calls)
sudo apt-get update
sudo apt-get install git git-svn subversion curl
```


## Part 1: Migrating from SVN to Local Git Repositories

This part uses the svn_to_git_migrator.sh script to convert your SVN repositories into high-fidelity, local Git repositories on your server.

### Step 1.1: Configure the Migration Script

Open the svn_to_git_migrator.sh script and edit the variables in the configuration section at the top.
```bash

# --- CONFIGURATION (EDIT THESE 3 LINES) ---

# 1. Path to the parent directory CONTAINING all your SVN project folders.
SVN_PARENT_DIR="/var/svn"

# 2. Absolute path for the authors file that will be created/read.
AUTHORS_FILE="/var/migration/authors.txt"

# 3. Destination directory where the new Git repositories will be created.
GIT_DEST_DIR="/var/git_migrated"
```
### Step 1.2: First Run - Generate the Authors File

The first time you run the script, its only goal is to scan your entire SVN history and create a mapping file of all commit authors it finds.
```bash

chmod +x svn_to_git_migrator.sh
./svn_to_git_migrator.sh
```
After it finishes, you will find a new file at the path you specified for AUTHORS_FILE. The script will then stop.

### Step 1.3: Edit the Authors File

Open the newly created authors.txt file. You need to map the SVN usernames to proper Git author formats (Full Name <email@example.com>).

Before:

svn_user1 = Full Name <email@example.com>
another_user = Full Name <email@example.com>

After:

svn_user1 = Alice Smith <alice@company.com>
another_user = Bob Johnson <bob@company.com>

### Step 1.4: Second Run - Perform the Full Migration

Run the script again. Now that the authors file is complete, the script will proceed with the full migration.
```bash

./svn_to_git_migrator.sh
```

It will iterate through each SVN project, convert it to a Git repository, and place it in your GIT_DEST_DIR. This may take a long time depending on your history size. The script is resumable; if it fails, you can simply run it again.

## Part 2: Uploading Repositories to GitLab

This part uses the upload_to_gitlab.sh script to take the local repositories you just created and automatically provision them on your GitLab instance.

### Step 2.1: GitLab Pre-flight - Create Tokens and Keys

Before running the script, you need to set up the credentials it will use to communicate with GitLab.

#### A. Create a GitLab Personal Access Token (PAT)

The script needs a token to authenticate with the GitLab API to create projects.

    In the top-right corner of GitLab, click your avatar and select Edit profile.

    In the left menu, go to Access Tokens.

    Give your token a Token name (e.g., "Migration Script").

    Check the api scope. This is essential.

    Click Create personal access token.

    Important: Copy the token immediately and save it somewhere safe. You will not be able to see it again after you leave the page.

#### B. Add your SSH Public Key to GitLab

For passwordless git push operations, the server running the script needs its SSH key authorized by your GitLab account.

    Check for an existing SSH key on your server:
```bash

ls -la ~/.ssh
```

Look for files like id_ed25519.pub or id_rsa.pub.

If you don't have one, generate it:
```bash

# Replace the email with your own
ssh-keygen -t ed25519 -C "your_email@example.com"
# Press Enter three times to accept defaults and create a key with no passphrase.
```

Copy your public key:
```bash

    cat ~/.ssh/id_ed25519.pub
```

    Copy the entire output.

    Add the key to GitLab:

        Go back to Edit profile > SSH Keys.

        Paste your key into the Key field, give it a Title, and click Add key.

### Step 2.2: Configure the Upload Script

Open the upload_to_gitlab.sh script and fill in all the configuration variables at the top.

    LOCAL_GIT_REPOS_DIR should match the GIT_DEST_DIR from the previous script.

    Fill in your GitLab instance details, token, group info, and SSH port.

    The APACHE_USER and APACHE_PASS variables are optional. Only fill them in if your GitLab instance is protected by Apache Basic Authentication.

### Step 2.3: Run the Upload Script

Now you are ready to create and upload all projects.
```bash

chmod +x upload_to_gitlab.sh
./upload_to_gitlab.sh
```

The script will loop through each local repository, make an API call to create the corresponding project in GitLab, and then push the full history with all branches and tags.


# ESPAÑOL - Kit de Herramientas para Migración de SVN a GitLab Auto-alojado

Este repositorio contiene un conjunto de potentes scripts de Bash para automatizar completamente la migración desde una configuración de SVN con múltiples repositorios a una instancia de GitLab auto-alojada.

El proceso se divide en dos scripts distintos y robustos: uno para la conversión local de SVN a Git, y otro para aprovisionar esos repositorios en tu servidor de GitLab a través de su API.

## Prerrequisitos

Estos scripts están diseñados para un entorno Linux y han sido probados en **Debian**. Antes de empezar, necesitarás algunas herramientas de línea de comandos esenciales.

```bash
# Instalar Git, el ayudante git-svn, Subversion (para svn list), y curl (para llamadas a la API)
sudo apt-get update
sudo apt-get install git git-svn subversion curl
```

## Parte 1: Migración de SVN a Repositorios Git Locales

Esta parte utiliza el script svn_to_git_migrator.sh para convertir tus repositorios de SVN en repositorios Git locales de alta fidelidad en tu servidor.

### Paso 1.1: Configurar el Script de Migración

Abre el script svn_to_git_migrator.sh y edita las variables en la sección de configuración de la parte superior.
```bash

# --- CONFIGURATION (EDIT THESE 3 LINES) ---

# 1. Ruta al directorio padre que CONTIENE todas las carpetas de tus proyectos SVN.
SVN_PARENT_DIR="/var/svn"

# 2. Ruta absoluta para el archivo de autores que se creará/leerá.
AUTHORS_FILE="/var/migration/authors.txt"

# 3. Directorio de destino donde se crearán los nuevos repositorios Git.
GIT_DEST_DIR="/var/git_migrated"
```

### Paso 1.2: Primera Ejecución - Generar el Archivo de Autores

La primera vez que ejecutes el script, su único objetivo es escanear todo tu historial de SVN y crear un archivo de mapeo con todos los autores de commits que encuentre.
```bash

chmod +x svn_to_git_migrator.sh
./svn_to_git_migrator.sh
```

Cuando termine, encontrarás un nuevo archivo en la ruta que especificaste para AUTHORS_FILE. El script se detendrá.

### Paso 1.3: Editar el Archivo de Autores

Abre el archivo authors.txt recién creado. Debes mapear los nombres de usuario de SVN a los formatos de autor de Git (Nombre Completo <email@ejemplo.com>).

Antes:

usuario_svn1 = Full Name <email@example.com>
otro_usuario = Full Name <email@example.com>

Después:

usuario_svn1 = Alicia Pérez <alicia@empresa.com>
otro_usuario = Roberto García <roberto@empresa.com>

### Paso 1.4: Segunda Ejecución - Realizar la Migración Completa

Ejecuta el script de nuevo. Ahora que el archivo de autores está completo, el script procederá con la migración completa.
```bash

./svn_to_git_migrator.sh
```

El script iterará a través de cada proyecto de SVN, lo convertirá en un repositorio Git y lo colocará en tu GIT_DEST_DIR. Esto puede llevar mucho tiempo dependiendo del tamaño de tu historial. El script es reanudable; si falla, simplemente puedes volver a ejecutarlo.

## Parte 2: Subida de Repositorios a GitLab

Esta parte utiliza el script upload_to_gitlab.sh para tomar los repositorios locales que acabas de crear y aprovisionarlos automáticamente en tu instancia de GitLab.

### Paso 2.1: Preparativos en GitLab - Token y Clave SSH

Antes de ejecutar el script, necesitas configurar las credenciales que usará para comunicarse con GitLab.

#### A. Crear un Token de Acceso Personal (PAT) de GitLab

El script necesita un token para autenticarse con la API de GitLab y poder crear proyectos.

    En la esquina superior derecha de GitLab, haz clic en tu avatar y selecciona Edit profile.

    En el menú de la izquierda, ve a Access Tokens.

    Dale un Token name a tu token (ej: "Script de Migración").

    Marca el permiso (scope) api. Esto es esencial.

    Haz clic en Create personal access token.

    Importante: Copia el token inmediatamente y guárdalo en un lugar seguro. No podrás volver a verlo después de salir de la página.

#### B. Añadir tu Clave Pública SSH a GitLab

Para operaciones git push sin contraseña, el servidor que ejecuta el script necesita que su clave SSH esté autorizada por tu cuenta de GitLab.

    Comprueba si ya tienes una clave SSH en tu servidor:
```bash

ls -la ~/.ssh
```

Busca archivos como id_ed25519.pub o id_rsa.pub.

Si no tienes una, genérala:
```bash

# Reemplaza el email por el tuyo
ssh-keygen -t ed25519 -C "tu_email@ejemplo.com"
# Pulsa Enter tres veces para aceptar los valores por defecto y crear una clave sin contraseña.
```

Copia tu clave pública:
```bash

    cat ~/.ssh/id_ed25519.pub
```

    Copia toda la salida.

    Añade la clave a GitLab:

        Vuelve a Edit profile > SSH Keys.

        Pega tu clave en el campo Key, dale un Title y haz clic en Add key.

### Paso 2.2: Configurar el Script de Subida

Abre el script upload_to_gitlab.sh y rellena todas las variables de configuración en la parte superior.

    LOCAL_GIT_REPOS_DIR debe coincidir con el GIT_DEST_DIR del script anterior.

    Rellena los detalles de tu instancia de GitLab, el token, la información del grupo y el puerto SSH.

    Las variables APACHE_USER y APACHE_PASS son opcionales. Rellénalas solo si tu instancia de GitLab está protegida por la autenticación básica de Apache.

### Paso 2.3: Ejecutar el Script de Subida

Ahora estás listo para crear y subir todos los proyectos.
```bash

chmod +x upload_to_gitlab.sh
./upload_to_gitlab.sh
```

El script recorrerá cada repositorio local, hará una llamada a la API para crear el proyecto correspondiente en GitLab y luego subirá el historial completo con todas las ramas y etiquetas.
