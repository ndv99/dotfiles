#!/bin/sh

echo "Installing dependencies: zsh vim bat stow"
sudo apt install zsh vim bat stow -y

echo "Installing ohmyzsh"
wget https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh
chmod +x install.sh
sh install.sh. --unattended --keep-zshrc
rm install.sh

echo "Installing powerlevel10k"
git clone git@github.com:romkatv/powerlevel10k.git ${ZSH_CUSTOM}/themes/powerlevel10k

echo "Installing plugins"
git clone git@github.com:zsh-users/zsh-syntax-highlighting.git ${ZSH_CUSTOM}/plugins/zsh-syntax-highlighting
git clone git@github.com:MichaelAquilina/zsh-you-should-use.git ${ZSH_CUSTOM}/plugins/zsh-you-should-use
git clone git@github.com:endaaman/lxd-completion-zsh.git ${ZSH_CUSTOM}/plugins/lxd-completion-zsh
git clone git@github.com:zsh-users/zsh-autosuggestions.git ${ZSH_CUSTOM}/plugins/zsh-autosuggestions

