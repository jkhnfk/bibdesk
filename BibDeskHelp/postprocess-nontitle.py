#!/usr/bin/python3

import sys

fnames = sys.argv[1:]

for fname in fnames:
    
    teximetaline = 0
    metaline = 0
    lines = []
    
    with open(fname, 'r', encoding='utf-8') as f:
        lines = f.readlines()

        for line in lines:
            if line[:34] == "<meta name=\"description\" content=\"":
                teximetaline = lines.index(line)
            if line[:34] == "<META NAME=\"DESCRIPTION\" CONTENT=\"":
                metaline = lines.index(line)
    
    if teximetaline > 0 and metaline > 0:
        
        lines[teximetaline] = lines[teximetaline][:34] + lines[metaline][34:]
        lines.pop(metaline)
        
        with open(fname, 'w', encoding='utf-8') as f:
            f.seek(0)
            for line in lines:
                f.write(line)
