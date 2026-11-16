#!/usr/bin/zsh

echo -e "Cloning repo."
git clone https://github.com/killswitchalias/vmsetup-kali.git 1>/dev/null

if [ $? -ne 0 ]; then
  echo -e "ERROR: Could not clone repo" >&2
  exit 1
fi

dir="$(pwd)/vmsetup-kali"

backup_file () {
    if [ -z "$1" ]; then
        return 1
    fi
    local FILE="$1"
    if [ -f "$FILE" ]; then
        echo -e "Creating backup of original $FILE"
        mv "$FILE" "$FILE.bak"
    fi
}

# Fixing zsh with custom files
echo -e "Moving zsh config files into place"
backup_file "$HOME/.zshrc"
sudo ln -s "${dir}/zsh/zshrc" "$HOME/.zshrc"
backup_file "$HOME/.zsh_aliases"
sudo ln -s "${dir}/zsh/zsh_aliases" "$HOME/.zsh_aliases"
backup_file "$HOME/.zsh_functions"
sudo ln -s "${dir}/zsh/zsh_functions" "$HOME/.zsh_functions"
backup_file "$HOME/.zsh_prompt_script"
sudo ln -s "${dir}/zsh/zsh_prompt_script" "$HOME/.zsh_prompt_script"

#echo -e "Setting zsh as default shell"
#chsh -s /bin/zsh # Already is default shell.

# Setting wallpaper for XFCE4
echo -e "Setting up wallpaper"
backup_file "$HOME/Pictures/wp.jpg"
sudo ln -s "${dir}/style/wp.jpg" "$HOME/Pictures/wp.jpg"

# Forcibly set on all attached wallpapers
echo "$(xrandr | grep connected | grep -v -e disconnected -e "^e" | awk '{print "/backdrop/screen0/monitor" $1 "/workspace0/last-image"}' && xfconf-query -c xfce4-desktop -l | grep last-image)" | sort | uniq | while read monitor; do
    xfconf-query --channel xfce4-desktop --property "$monitor" -n -t string -s "$HOME/Pictures/wp.jpg"
done

# Set wallpaper on lightdm greeter
echo -e "\nbackground = $HOME/Pictures/wp.jpg" >> /etc/lightdm/lightdm-gtk-greeter.conf

# Turning off screensaver and locking after time
echo -e "Turning off screensaver and locking after timeout"
xfconf-query -c xfce4-screensaver -n -t bool -p /saver/enabled -s false
#xfconf-query -c xfce4-screensaver -n -t bool -p /lock/enabled -s false
xfconf-query -c xfce4-screensaver -p /lock/timeout -s 0 -n -t int

# Default position for rockyou in kali
if [ -f "/usr/share/wordlists/rockyou.txt.gz" ] && [ ! -f "/usr/share/wordlists/rockyou.txt" ]; then
    echo -e "Unzipping rockyou"
    sudo gunzip /usr/share/wordlists/rockyou.txt.gz
else
    if [ ! -f "/usr/share/wordlists/rockyou.txt.gz" ]; then
        echo -e "The file rockyou.txt.gz does not exist"
    fi
    if [ -f "/usr/share/wordlists/rockyou.txt" ]; then
        echo -e "Rockyou was already unzipped"
    fi
fi

# TMUX settings
  echo -e "Setting simple tmux settings"
if [ -f "$HOME/.tmux.conf" ]; then
    echo -e "Warning: Tmux config detected in $HOME/.tmux.conf"
fi
echo -e "set -g mouse on\n" >> "$HOME/.tmux.conf"
mkdir -p ~/logs
tmuxLogCommand="'pipe-pane -o \"stdbuf -oL cat >> ~/logs/tmux-\$(date +%Y-%m-%d)_\$(date +%H:%M:%S)_S#{session_name}_W#{window_index}_P#{pane_index}.log\"'"
echo -e "set-hook -g pane-focus-in ${tmuxLogCommand}\n" >> "$HOME/.tmux.conf"
echo -e "set-hook -g after-new-window ${tmuxLogCommand}\n" >> "$HOME/.tmux.conf"
echo -e "set-hook -g after-split-window ${tmuxLogCommand}\n" >> "$HOME/.tmux.conf"
echo -e "set-option -g history-limit 50000\n" >> "$HOME/.tmux.conf"

# NANO conf
echo -e "Setting simple nano settings"
echo -e "set tabsize 4\n" >> "$HOME/.nanorc"
echo -e "set tabstospaces\n" >> "$HOME/.nanorc"


# SSH keygen
if [ ! -f "$HOME/.ssh/id_rsa" ]; then
    echo -e "Generating ssh-keys"
    ssh-keygen -t rsa -f "$HOME/.ssh/id_rsa" -N ""
else
    echo -e "SSH-keys detected in $HOME/.ssh/id_rsa"
fi

# Tools
toolsdir="${dir}/tools"
cd "$toolsdir"
echo -e "Setting up tools"
bash "${toolsdir}/install.sh"
cd "$dir"

echo -e "Finished"
echo -e "Remember to update and upgrade"
echo -e "[-] Equipping changes"
source "$HOME/.zshrc" && source "$HOME/.zsh_prompt_script" && exec $SHELL || zsh
