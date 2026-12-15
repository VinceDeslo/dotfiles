def with_context_variants($contexts):
  . as $rule
  | $rule,
    ($rule
      | select(.argv.prefix != null and (.argv.prefix[0] | startswith("--context") | not))
      | $contexts[] as $context
      | (.argv.prefix |= ["--context", $context] + .),
        (.argv.prefix |= ["--context=" + $context] + .));

def full_access_contexts:
  [(.allow // [])[].argv.prefix // empty
    | if length == 2 and .[0] == "--context" then .[1]
      elif length == 1 and (.[0] | startswith("--context=")) then .[0] | ltrimstr("--context=")
      else empty end];

reduce ($cliContexts | to_entries[]) as $cli (.;
  if .command_policies.commands[$cli.key].from.session.invocation_policy == null
  then .
  else .command_policies.commands[$cli.key].from.session.invocation_policy |= (
    full_access_contexts as $fullAccessContexts
    | ($cli.value - $fullAccessContexts) as $restrictedContexts
    | if .allow == null then . else .allow |= [.[] | with_context_variants($cli.value)] end
    | if .deny == null then . else .deny |= [.[] | with_context_variants($restrictedContexts)] end)
  end)
