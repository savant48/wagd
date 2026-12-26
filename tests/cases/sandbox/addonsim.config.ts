// The project for wow-sandbox (AddonSim). How to run it: README.md here.
// RMF_FLB may name the installed ForeverLevelingBiS folder; without it fl13 checks the state with no FLB.
const flb = process.env.RMF_FLB;
export default {
  addons: ["../../../RaidManagerForever", "../../../RaidManagerForever_Dev", "../../../RaidManagerForever_Shopping", ...(flb ? [flb] : [])],
  installed: [],
  scenarios: "sim/scenarios",
  plugins: ["sim/plugins/guild.lua", "sim/plugins/raid.lua"],
};
