#!/bin/bash

rm -rf  ~/.config/resolvers/*
mkdir -p ~/.config ~/.config/resolvers
wget -q --show-progress https://raw.githubusercontent.com/trickest/resolvers/refs/heads/main/resolvers.txt -O ~/.config/resolvers/resolvers.txt
wget -q --show-progress https://raw.githubusercontent.com/trickest/resolvers/refs/heads/main/resolvers-trusted.txt -O ~/.config/resolvers/resolvers-trusted.txt
cat ~/.config/resolvers/resolvers.txt | anew >> ~/.config/resolvers/resolver_tmp.txt
cat ~/.config/resolvers/resolvers-trusted.txt | anew >> ~/.config/resolvers/resolver_tmp.txt
cat ~/.config/resolvers/resolver_tmp.txt | anew >> ~/.config/resolvers/resolver.txt
rm -rf ~/.config/resolvers/resolver_tmp.txt

echo -e "\n\nResolvers Downloaded in ~/.config/resolvers\n\n~/.config/resolvers/resolvers.txt\n~/.config/resolvers/resolvers-trusted.txt\n~/.config/resolvers/resolver.txt"
