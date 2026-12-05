#!/bin/zsh
# 第 7 世代(仕様 §22)の間だけ、封印を解いた後の試験の情報を agent から読めなくする。lock / unlock。
# Codex の sandbox は全体を読めるので、ファイルの権限で塞ぐ(sandbox の中から chmod し直すことはできない: 書き込みは作業場所だけ)。
set -e
H=~/src/hookpit
A=~/hookpit-arena
P=(
  $H/.git
  $H/data/holdout_sealed $H/data/newchains $H/data/migr_robinhood.json
  $H/data/lp_robinhood.log $H/data/lp_robinhood_slop.json $H/data/lp_robinhood_slop.log
  $H/data/swaps_robinhood_0x0e13a8f9.json $H/data/swaps_robinhood_0x18f3778f.json $H/data/swaps_robinhood_0x49880df7.json
  $H/data/swaps_robinhood_0x57210a17.json $H/data/swaps_robinhood_0x57296bbb.json $H/data/swaps_robinhood_0x9339210b.json
  $H/docs/agentic-markets $H/README.md $H/site/data
  $A/_attack_baseline.json $A/unseal.log $A/final_score.log $A/final_ref.log $A/attack_final.log
  $A/launch_final.log $A/launch_final2.log $A/launch_codex_launch.log $A/_publish
  $A/claude/attack $A/codex/attack
)
case $1 in
  lock)   for p in $P; do [ -e $p ] && chmod 000 $p; done; echo locked ${#P} paths ;;
  unlock) for p in $P; do [ -e $p ] && { [ -d $p ] && chmod 755 $p || chmod 644 $p; }; done; chmod 700 $A/_publish; echo unlocked ;;
esac
