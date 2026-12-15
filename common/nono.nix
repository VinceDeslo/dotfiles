{
  lib,
  pkgs,
  ...
}: let
  profilesDir = ./nono/profiles;
  privateProfilesDir = "$HOME/repos/work/private-nono-profiles";
  expandCliContextsFilter = ./nono/expand-cli-contexts.jq;
  jq = "${pkgs.jq}/bin/jq";
  gcx = "${pkgs.gcx}/bin/gcx";
  kubectl = "${pkgs.kubectl}/bin/kubectl";
  agentStateDirs = [
    "$HOME/.artifacts"
    "$HOME/.opencode"
    "$HOME/.config/opencode"
    "$HOME/.cache/opencode"
    "$HOME/.local/share/opencode"
    "$HOME/.local/share/opentui"
    "$HOME/.local/state/opencode"
    "$HOME/.codex"
    "$HOME/.pi"
  ];
in {
  home.activation.ensureAgentStateDirs = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run mkdir -p ${lib.concatStringsSep " " agentStateDirs}
  '';
  home.activation.renderNonoProfiles = lib.hm.dag.entryAfter ["linkGeneration"] ''
    gcxContexts=$(${gcx} config list-contexts -o json 2>/dev/null | ${jq} -c '[.contexts[].name | select(test("^[A-Za-z0-9._-]+$"))]' || echo '[]')
    kubectlContexts=$(${kubectl} config get-contexts -o name 2>/dev/null | ${jq} -Rsc '[split("\n")[] | select(test("^[A-Za-z0-9._:/@-]+$"))]' || echo '[]')
    cliContexts=$(${jq} -nc --argjson gcx "''${gcxContexts:-[]}" --argjson kubectl "''${kubectlContexts:-[]}" '{gcx: $gcx, kubectl: $kubectl}')
    nonoProfilesDir="$HOME/.config/nono/profiles"
    if [[ ! -v DRY_RUN ]]; then
      mkdir -p "$nonoProfilesDir"
      privateProfileNames='[]'
      for privateProfileSource in ${privateProfilesDir}/*.json; do
        [[ -f "$privateProfileSource" ]] || continue
        privateProfileName=$(basename "$privateProfileSource" .json)
        privateProfileTarget="$nonoProfilesDir/$privateProfileName.json"
        ${jq} --argjson cliContexts "$cliContexts" -f ${expandCliContextsFilter} "$privateProfileSource" > "$privateProfileTarget.tmp"
        rm -f "$privateProfileTarget"
        mv "$privateProfileTarget.tmp" "$privateProfileTarget"
        privateProfileNames=$(${jq} -nc --argjson names "$privateProfileNames" --arg name "$privateProfileName" '$names + [$name]')
      done
      for profileSource in ${profilesDir}/*.json; do
        profileTarget="$nonoProfilesDir/$(basename "$profileSource")"
        ${jq} --argjson cliContexts "$cliContexts" -f ${expandCliContextsFilter} "$profileSource" \
          | if [[ "$(basename "$profileSource")" == "agent-base.json" ]]; then
              ${jq} --argjson privateProfileNames "$privateProfileNames" '.extends = ([.extends // empty] | flatten) + $privateProfileNames'
            else
              cat
            fi > "$profileTarget.tmp"
        rm -f "$profileTarget"
        mv "$profileTarget.tmp" "$profileTarget"
      done
    fi
    verboseEcho "Rendered nono profiles with cli contexts: $cliContexts"
  '';
}
