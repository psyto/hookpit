#!/bin/zsh
# 第 4〜6 世代を続けて回す(本人の決定 12-04: 第 6 世代で止める)。各世代の後に tools/after_gen.py。最後にページのデータを書き出す。
cd ~/src/hookpit
while pgrep -f "arena.py gen 4" >/dev/null; do sleep 30; done
python3 -u tools/after_gen.py 4 >> data/pipeline.log 2>&1
for g in 5 6; do
  python3 -u tools/arena.py gen $g 60 > data/gen$g.log 2>&1
  python3 -u tools/after_gen.py $g >> data/pipeline.log 2>&1
done
python3 -u tools/export_demo.py > data/export.log 2>&1 && git add site/data && git -c user.name=psyto -c user.email=saito.hiroyuki@gmail.com commit -q -m "Demo data: generations 0-6

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" && git push -q
echo "PIPELINE DONE $(date)" >> data/pipeline.log
