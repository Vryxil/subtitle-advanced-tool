#!/bin/bash

GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

OUT_DIR="$HOME/Subtitle-Advanced-Tool"
mkdir -p "$OUT_DIR"

for cmd in mkvmerge ffmpeg fzf jq grep python3 sed column; do
    if ! command -v "$cmd" &>/dev/null; then
        echo -e "${RED}Falta la herramienta: $cmd${NC}"
        exit 1
    fi
done

custom_sort() {
    python3 -c '
import sys
import re

# Lee la lista de archivos que le pasa el comando find por tubería
lines = [line.strip() for line in sys.stdin if line.strip()]

def sort_key(s):
    # Divide el string en partes de texto y números
    parts = re.split(r"(\d+)", s)
    res = []
    for p in parts:
        if p.isdigit():
            # Convierte a negativo para ordenar de mayor a menor
            res.append(-int(p))
        else:
            # Texto en minúsculas para un orden alfabético A-Z limpio
            res.append(p.lower())
    return res

lines.sort(key=sort_key)

for line in lines:
    print(line)
'
}

aplicar_estilos_python() {
    local IN_FILE="$1"
    local OUT_DIR_PATH="$2"
    local PURIFICAR="$3"
    local ESTILOS="$4"
    local SDH="$5"
    local FIX_PUNCT="$6"

    python3 - "$IN_FILE" "$OUT_DIR_PATH" "$PURIFICAR" "$ESTILOS" "$SDH" "$FIX_PUNCT" << 'EOF'
import sys
import os
import re
from pathlib import Path

try:
    import pysubs2
except ImportError:
    print("Error CRÍTICO: Falta la librería 'pysubs2'.\nInstálala ejecutando: pip install pysubs2")
    sys.exit(1)

def process_ass_file(input_path, output_dir, do_purify, do_styles, do_sdh, do_fix_punct):
    try:
        subs = pysubs2.load(str(input_path))
    except Exception as e:
        print(f"[!] Error al cargar {input_path.name}: {e}")
        return False

    # --- 1. APLICAR ESTILOS GENERALES ---
    if do_styles:
        try:
            res_x = int(subs.info.get("PlayResX", 1920))
            res_y = int(subs.info.get("PlayResY", 1080))
        except ValueError:
            res_x, res_y = 1920, 1080

        if res_x == 0 or res_y == 0:
            res_x, res_y = 1920, 1080
            
        subs.info["PlayResX"] = str(res_x)
        subs.info["PlayResY"] = str(res_y)

        calc_fontsize = int(res_y * 0.048)
        calc_outline = max(2, int(res_y * 0.0035)) 
        calc_shadow = max(1, int(res_y * 0.0015))

        for style_name, style in subs.styles.items():
            style.fontname = "Arial"
            style.bold = True 
            style.primarycolor = pysubs2.Color(255, 255, 255)
            style.outlinecolor = pysubs2.Color(0, 0, 0)
            style.backcolor = pysubs2.Color(0, 0, 0, 128)
            style.outline = calc_outline
            style.shadow = calc_shadow
            style.borderstyle = 1
            
            is_dialogue = False
            
            name_lower = style_name.lower()
            if name_lower in ["default", "main", "dialogue", "normal"]:
                is_dialogue = True
            elif style.alignment in (2, 8):
                is_dialogue = True
            
            if is_dialogue:
                style.fontsize = calc_fontsize

    # --- 2. PROCESAR LÍNEAS ---
    clean_events = []
    seen_lines = set() 
    prev_line = None

    for line in subs:
        if line.is_comment:
            continue

        if do_styles:
            def clean_basic_tags(match):
                content = match.group(0)
                return re.sub(r'\\[ibus]([01]|\d{2,3})?(?=\\|})', '', content)
            
            text = re.sub(r'\{[^}]+\}', clean_basic_tags, line.text)
            line.text = text.replace('{}', '')

        if do_fix_punct:
            line.text = re.sub(r'([?!,])\.(?!\.)', r'\1', line.text)

            if prev_line is not None:
                text_clean = re.sub(r'\{[^}]+\}', '', line.text).replace(r'\N', ' ').strip()
                if re.match(r'^[\W_]*[a-zñáéíóúü]', text_clean):
                    prev_clean = re.sub(r'\{[^}]+\}', '', prev_line.text).replace(r'\N', ' ').strip()
                    if prev_clean.endswith('.') and not prev_clean.endswith('..'):
                        prev_line.text = re.sub(r'\.(?=(?:\s|\\N|\{[^}]+\})*$)', '', prev_line.text)

        if do_sdh:
            temp_text = re.sub(r'\[.*?\]|\(.*?\)|【.*?】|（.*?）', '', line.text)
            temp_text = re.sub(r'[♪♫]', '', temp_text)

            parts = temp_text.split(r'\N')
            clean_parts = []
            
            for p in parts:
                p = re.sub(r'^(\s*\{[^}]+\}\s*)*[A-Za-zÁ-Úá-úñÑ0-9\s.-]{1,30}:\s*', r'\1', p)
                text_without_tags = re.sub(r'\{[^}]+\}', '', p).strip()
                if text_without_tags:
                    clean_parts.append(p.strip())
            
            line.text = r'\N'.join(clean_parts)
            
            if not re.sub(r'\{[^}]+\}', '', line.text).strip():
                continue

        if do_purify:
            style_lower = line.style.lower()

            if re.search(r'(?<![a-z])(op\d*|ed\d*|opening|ending|opr|ope|edr|ede|karaoke|romaji|kanji|song|lyrics?|insert)(?![a-z])', style_lower):
                continue 
                
            if len(re.findall(r'\\[kK][a-zA-Z]*\d+', line.text)) >= 3:
                continue

            if "fx" in line.effect.lower():
                continue

            is_sign_tag = re.search(r"\\(pos|move|clip|iclip|org|fr[xyz]|fsc[xy]|p[1-9])", line.text)
            is_sign_style = re.search(r'\b(sign|cartel|top|title|screen|text)\b', style_lower)
            
            if is_sign_tag or is_sign_style:
                continue

            if not line.text.strip():
                continue

            identifier = (line.start, line.end, line.text.strip())
            if identifier in seen_lines:
                continue 
            seen_lines.add(identifier)

        clean_events.append(line)
        prev_line = line

    if (do_purify or do_sdh or do_fix_punct) and not clean_events:
        print(f"[!] ADVERTENCIA: '{input_path.name}' quedó vacío tras la limpieza. Se omite el guardado.")
        return False

    subs.events = clean_events

    # --- 3. GUARDAR LOS CAMBIOS ---
    if do_styles:
        keys_to_keep = ['Title', 'ScriptType', 'WrapStyle', 'PlayResX', 'PlayResY']
        for key in list(subs.info.keys()):
            if key not in keys_to_keep:
                del subs.info[key]

        subs.info['WrapStyle'] = '0'
        subs.info['ScaledBorderAndShadow'] = 'yes'

    output_dir.mkdir(parents=True, exist_ok=True)
    
    output_path = output_dir / input_path.name
    temp_output_path = output_path.with_suffix(".tmp.ass")

    try:
        subs.save(str(temp_output_path))
        temp_output_path.replace(output_path)
        print(f"[\033[0;32mOK\033[0m] Archivo procesado correctamente.")
        return True

    except Exception as e:
        print(f"[ERROR] Falló el guardado de {input_path.name}: {e}")
        if temp_output_path.exists():
            os.remove(temp_output_path)
        return False

if __name__ == "__main__":
    in_file = Path(sys.argv[1])
    out_dir = Path(sys.argv[2])
    purify_flag = sys.argv[3].lower() == 's'
    styles_flag = sys.argv[4].lower() == 's'
    sdh_flag = sys.argv[5].lower() == 's' if len(sys.argv) > 5 else False
    fix_punct_flag = sys.argv[6].lower() == 's' if len(sys.argv) > 6 else False
    process_ass_file(in_file, out_dir, purify_flag, styles_flag, sdh_flag, fix_punct_flag)
EOF
}

menu_acciones_archivo() {
    local ARCHIVO_ACTUAL="$1"
    
    while true; do
        local EXT="${ARCHIVO_ACTUAL##*.}"
        local OPCIONES=""
        
        if [[ "${EXT,,}" == "ass" ]]; then
            OPCIONES="1. S-fix\n2. Ass-purifier\n3. Estilos\n4. Limpieza SDH\n5. Fix-Puntos"
        else
            OPCIONES="1. Convertir a .ass"
        fi
        
        local ACCION=$(echo -e "$OPCIONES" | fzf --height=11 --layout=reverse --border --prompt="Acción para $(basename "$ARCHIVO_ACTUAL") > ")
        
        [ -z "$ACCION" ] && break
        
        echo -e "\nProcesando: ${CYAN}$ARCHIVO_ACTUAL${NC}"
        local DIR_ACTUAL=$(dirname "$ARCHIVO_ACTUAL")
        
        if [[ "$ACCION" == *"Convertir"* ]]; then
            local NUEVO_ARCHIVO="${ARCHIVO_ACTUAL%.*}.ass"
            echo -e "${YELLOW}Convirtiendo a .ass...${NC}"
            ffmpeg -y -i "$ARCHIVO_ACTUAL" "$NUEVO_ARCHIVO" -loglevel error
            
            if [ $? -eq 0 ]; then
                echo -e "${GREEN}✔ Convertido con éxito: $(basename "$NUEVO_ARCHIVO")${NC}"
                # Eliminamos el archivo original tras la conversión exitosa
                rm "$ARCHIVO_ACTUAL"
                echo -e "${GREEN}✔ Archivo original eliminado: $(basename "$ARCHIVO_ACTUAL")${NC}"
                # Actualizamos la variable para seguir trabajando con el nuevo .ass
                ARCHIVO_ACTUAL="$NUEVO_ARCHIVO"
            else
                echo -e "${RED}✘ Error al convertir.${NC}"
            fi
            
        elif [[ "$ACCION" == *"S-fix"* ]]; then
            sed -i 's/ *\\n */\\N/g' "$ARCHIVO_ACTUAL"
            if [ $? -eq 0 ]; then
                echo -e "${GREEN}✔ Saltos de línea (\\n) corregidos con éxito.${NC}"
            else
                echo -e "${RED}✘ Error al intentar modificar el archivo.${NC}"
            fi
            
        elif [[ "$ACCION" == *"Ass-purifier"* ]]; then
            echo -e "${YELLOW}Purificando archivo...${NC}"
            aplicar_estilos_python "$ARCHIVO_ACTUAL" "$DIR_ACTUAL" "s" "n" "n" "n"
            
        elif [[ "$ACCION" == *"Estilos"* ]]; then
            echo -e "${YELLOW}Aplicando estilos...${NC}"
            aplicar_estilos_python "$ARCHIVO_ACTUAL" "$DIR_ACTUAL" "n" "s" "n" "n"
            
        elif [[ "$ACCION" == *"Limpieza SDH"* ]]; then
            echo -e "${YELLOW}Limpiando SDH...${NC}"
            aplicar_estilos_python "$ARCHIVO_ACTUAL" "$DIR_ACTUAL" "n" "n" "s" "n"
            
        elif [[ "$ACCION" == *"Fix-Puntos"* ]]; then
            echo -e "${YELLOW}Corrigiendo puntuación (?. !. ,. y continuaciones)...${NC}"
            aplicar_estilos_python "$ARCHIVO_ACTUAL" "$DIR_ACTUAL" "n" "n" "n" "s"
        fi
        
        echo ""
        read -n 1 -r -p "¿Deseas hacer alguna otra cosa con este archivo? (s/n): " RESPUESTA
        echo ""
        
        if [[ "${RESPUESTA,,}" != "s" ]]; then
            break
        fi
    done
}

TIPO_TRABAJO=$(printf "1. Trabajar sobre un video\n2. Trabajar sobre un subtítulo" | fzf --height=10 --layout=reverse --border --prompt="¿Qué deseas procesar? > ")
[ -z "$TIPO_TRABAJO" ] && exit 0

if [[ "$TIPO_TRABAJO" == *"video"* ]]; then
    mkdir -p "$OUT_DIR"

    MKV_FILE=$(find . -maxdepth 1 -name "*.mkv" | sed 's|^\./||' | custom_sort | fzf --height=20 --layout=reverse --border --prompt="Anime > ")
    [ -z "$MKV_FILE" ] && exit 0

    echo -e "Procesando: ${CYAN}$MKV_FILE${NC}"

    EP_NUM=$(echo "$MKV_FILE" | grep -oP '(?<= - )\d{2,4}(?=\D|$)|(?<=[eE])\d{2,4}(?=\D|$)|(?<=_)\d{2,4}(?=\D)|(?<=\[)\d{2,3}(?=\])' | head -n 1)

    if [ -z "$EP_NUM" ]; then
        EP_NUM="${MKV_FILE%.*}"
        echo -e "${YELLOW}Número de capítulo no detectado. Usando nombre original.${NC}"
    else
        echo -e "Capítulo detectado: ${GREEN}$EP_NUM${NC}"
    fi

    TRACK_INFO=$(mkvmerge -J "$MKV_FILE" | jq -r '.tracks[] | select(.type=="subtitles") | "\(.id) | \(.properties.codec_id // "N/A") | \(.properties.language // "und") | \(.properties.track_name // "-")"')

    if [ -z "$TRACK_INFO" ]; then
        echo -e "${RED}Sin subtítulos.${NC}"
        exit 1
    fi

    SELECTED=$(echo "$TRACK_INFO" | column -t -s "|" | fzf --height=20 --layout=reverse --border --prompt="Subtítulo > " --header="ID  CODEC  IDIOMA  NOMBRE")
    [ -z "$SELECTED" ] && exit 0

    TRACK_ID=$(echo "$SELECTED" | awk '{print $1}')
    REAL_CODEC=$(echo "$SELECTED" | awk '{print $2}')

    IS_ORIGINALLY_ASS=0
    case "$REAL_CODEC" in
        *"ASS"*|*"SSA"*) 
            EXT=".ass"
            IS_ORIGINALLY_ASS=1 
            ;;
        *"PGS"*) 
            EXT=".sup" 
            ;;
        *"VOBSUB"*) 
            EXT=".sub" 
            ;;
        *"SubRip"*|*"SRT"*) 
            EXT=".srt" 
            ;;
        *) 
            EXT=".srt" 
            ;;
    esac

    echo -e "Formato asignado: ${YELLOW}$EXT${NC}"
    FINAL_NAME="${EP_NUM}${EXT}"

    echo -e "${CYAN}Destino: $OUT_DIR${NC}"
    read -e -t 10 -p "Guardar como: " -i "$FINAL_NAME" INPUT_NAME
    [ -z "$INPUT_NAME" ] && INPUT_NAME="$FINAL_NAME"

    FULL_PATH="${OUT_DIR}/${INPUT_NAME}"

    echo -e "\nExtrayendo en: $FULL_PATH"
    ffmpeg -y -i "$MKV_FILE" -map 0:"$TRACK_ID" -c copy "$FULL_PATH" -loglevel error

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✔ Extraído y guardado correctamente en: $FULL_PATH${NC}\n"
        
        if [[ "$EXT" != ".sup" && "$EXT" != ".sub" ]]; then
            read -n 1 -r -p "¿Deseas hacer algo más con este subtítulo recién extraído? (s/n): " resp_extra
            echo ""
            
            if [[ "${resp_extra,,}" == "s" ]]; then
                menu_acciones_archivo "$FULL_PATH"
            fi
        fi
        echo -e "\n${GREEN}✔ Proceso finalizado.${NC}"
    else
        echo -e "${RED}✘ Error al extraer${NC}"
    fi

elif [[ "$TIPO_TRABAJO" == *"subtítulo"* ]]; then
    echo -e "${YELLOW}Selecciona el archivo sobre el que deseas trabajar:${NC}"
    
    ARCHIVO_ELEGIDO=$(find . -maxdepth 1 -type f \( -iname "*.srt" -o -iname "*.vtt" -o -iname "*.ssa" -o -iname "*.ass" \) | sed 's|^\./||' | custom_sort | fzf --height=20 --layout=reverse --border --prompt="Subtítulo > ")
    
    [ -z "$ARCHIVO_ELEGIDO" ] && exit 0

    menu_acciones_archivo "$ARCHIVO_ELEGIDO"
    
    echo -e "\n${GREEN}✔ Proceso finalizado.${NC}"
fi
