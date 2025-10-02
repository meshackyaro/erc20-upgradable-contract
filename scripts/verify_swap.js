const hre = require("hardhat");

async function main() {
  const swapFacet = process.env.SWAP_FACET_ADDRESS;
  const swapInit = process.env.SWAP_INIT_ADDRESS;
  if (!swapFacet || !swapInit) throw new Error("Set SWAP_FACET_ADDRESS and SWAP_INIT_ADDRESS");

  console.log("Verifying SwapFacet:", swapFacet);
  try {
    await hre.run("verify:verify", { address: swapFacet, constructorArguments: [] });
  } catch (e) { console.error("SwapFacet verify:", e.message); }

  console.log("Verifying SwapInit:", swapInit);
  try {
    await hre.run("verify:verify", { address: swapInit, constructorArguments: [] });
  } catch (e) { console.error("SwapInit verify:", e.message); }
}

if (require.main === module) {
  main().then(() => process.exit(0)).catch((e) => { console.error(e); process.exit(1); });
}

module.exports = { main };


