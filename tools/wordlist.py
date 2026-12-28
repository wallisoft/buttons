#!/usr/bin/env python3
"""The word game's word list, for the server (server/words.php).

    python3 tools/wordlist.py ENABLE.txt BOOKWORDS.tsv OUTFOLDER

ENABLE.txt is the ENABLE word list (public domain), one word a line. BOOKWORDS.tsv is word, uses, books: how many
books of a library each word is found in (counts only, made by words/bookwords.py; no text of any book). Words of two
to eight letters are kept (the board is eight wide), with the few modern words below added. Out come two PHP files:
words.php (word => how many books it is in: the tablet's easier levels play only well-used words) and grams.php
(a word's letters in order => the words those letters make); and wordlist.txt, the same in one file for the app to
carry (a line for each set of letters: aet=ate:5 eat:9 tea:7), which belongs beside Buttons.vml."""
import sys, collections
MORE = """online email emails emailed website websites internet texted texting app apps selfie selfies blog blogs blogger
blogged blogging babysit babysat babysits inbox inboxes emoji emojis ringtone newbie newbies offline username soulmate
lifespan podcast podcasts hashtag teabag stepdad stepmom lunchbox toolkit firewall login webcam helpline spyware malware
facelift vape vaping meme memes barista baristas cardio prenup techno admin admins wannabe earbud earbuds trashcan
dumpster gonna gotta wanna kinda dunno sorta gotcha lemme meh zen bling manga parkour edamame ciabatta workflow scammer
scammers facepalm""".split()
enable, books, out = sys.argv[1], sys.argv[2], sys.argv[3]
words = {w for w in open(enable).read().split() if 2 <= len(w) <= 8 and w.isalpha() and w.isascii() and w.islower()} | set(MORE)
seen = {}
for line in open(books):
    w, _, b = line.split("\t")
    seen[w] = int(b)
grams = collections.defaultdict(list)
for w in sorted(words): grams["".join(sorted(w))].append(w)
with open(out + "/words.php", "w") as f:
    f.write("<?php return [" + ",".join(f"'{w}'=>{seen.get(w, 0)}" for w in sorted(words)) + "];\n")
with open(out + "/grams.php", "w") as f:
    f.write("<?php return [" + ",".join(f"'{k}'=>'{' '.join(v)}'" for k, v in sorted(grams.items())) + "];\n")
with open(out + "/wordlist.txt", "w") as f:
    for k, v in sorted(grams.items()): f.write(k + "=" + " ".join(f"{w}:{seen.get(w, 0)}" for w in v) + "\n")
print(len(words), "words,", len(grams), "sets of letters; in 150+ books:", sum(1 for w in words if seen.get(w, 0) >= 150),
      "60+:", sum(1 for w in words if seen.get(w, 0) >= 60), "15+:", sum(1 for w in words if seen.get(w, 0) >= 15), "3+:", sum(1 for w in words if seen.get(w, 0) >= 3))
