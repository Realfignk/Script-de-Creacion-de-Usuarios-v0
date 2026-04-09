#!/bin/bash

if [[ $EUID -ne 0 ]]; then
   echo -e "Error: Este script debe ser ejecutado con privilegios de superusuario (root)."
   exit 1
fi


MIN_LENGTH=8

validar_password() {
    local pass="$1"
    
    if [[ ${#pass} -lt $MIN_LENGTH ]]; then
        echo -e "Error: La contraseña debe tener al menos $MIN_LENGTH caracteres."
        return 1
    elif [[ ! "$pass" =~ [A-Z] ]]; then
        echo -e "Error: Debe contener al menos una letra mayúscula."
        return 1
    elif [[ ! "$pass" =~ [a-z] ]]; then
        echo -e "Error: Debe contener al menos una letra minúscula."
        return 1
    elif [[ ! "$pass" =~ [0-9] ]]; then
        echo -e "Error: Debe contener al menos un número."
        return 1
    elif [[ ! "$pass" =~ [[:punct:]] ]]; then
        echo -e "Error: Debe contener al menos un carácter especial (ej. !@#$%&*)."
        return 1
    fi
    return 0
}

echo -e "<<<Crear usuario>>>"

while true; do
    read -p "Nombre de usuario (login): " username
    if [[ -z "$username" ]]; then
        echo "El nombre de usuario no puede estar vacío."
    elif id "$username" &>/dev/null; then
        echo -e "El usuario '$username' ya existe en el sistema. Intenta con otro."
    else
        break
    fi
done

read -p "Nombre completo del usuario: " full_name

read -p "Shell por defecto [Presiona Enter para usar /bin/bash]: " shell
shell=${shell:-/bin/bash}

if ! grep -q "^$shell$" /etc/shells; then
    echo -e "'$shell' no se encuentra en /etc/shells. Se usará /bin/bash."
    shell="/bin/bash"
fi

read -p "Directorio Home [Presiona Enter para usar /home/$username]: " home_dir
home_dir=${home_dir:-/home/$username}

echo -e "<<<Configuración de Contraseña>>>"
echo "Reglas: Mínimo $MIN_LENGTH caracteres, 1 mayúscula, 1 minúscula, 1 número, 1 símbolo especial."

while true; do
    read -s -p "Introduce la contraseña: " password
    echo
    
    if validar_password "$password"; then
        read -s -p "Confirma la contraseña: " password_confirm
        echo
        
        if [[ "$password" == "$password_confirm" ]]; then
            echo -e "Contraseña válida y confirmada."
            break
        else
            echo -e "Error: Las contraseñas no coinciden. Inténtalo de nuevo."
        fi
    fi
    echo "-----------------------------------"
done

useradd -m -d "$home_dir" -s "$shell" -c "$full_name" "$username"


if [[ $? -eq 0 ]]; then
    echo "$username:$password" | chpasswd
    if [[ $? -eq 0 ]]; then
        echo -e "El usuario '$username' ha sido creado."
    else
        echo -e "Error al asignar la contraseña al usuario '$username'."
    fi
else
    echo -e "Error al crear el usuario '$username'."
fi
