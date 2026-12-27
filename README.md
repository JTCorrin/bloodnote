# Blood Notes

A notebook idea for learning Blood through short experiments. This workspace
currently contains a runnable example and two tests.

## Try a fallback

The local `./blood` launcher uses Blood 0.0.25 and Clang 23.1.8 from the
ignored `.tools/` directory. On another machine, follow the
[Blood setup guide](https://github.com/anomalyco/blood#get-started) and use
`blood` in place of `./blood`. Blood is pre-alpha, so examples can change
between releases.

```sh
./blood run fallback.main
./blood test
./blood guide effects
```

In [main.blood](examples/fallback/main.blood), `minutes` returns the last
expression in its body. The `?? 5` supplies a default when parsing fails.

1. Change `5` to `10` in `minutes`. Predict which test will fail, then run
   `./blood test`.
2. Remove `?? 10` and run `./blood check`. Which two failures must the
   function handle or pass to its caller?
3. Restore `?? 5` and rerun the tests.

Use `./blood guide style` for idioms and `./blood guide list` for more topics.
The [official skill](https://github.com/anomalyco/blood/blob/v0.0.25/skills/blood/SKILL.md)
is also available offline at `.tools/blood/share/skill/SKILL.md`.
