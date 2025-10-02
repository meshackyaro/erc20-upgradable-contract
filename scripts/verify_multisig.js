async function main() {
  const facet = process.env.MULTISIG_FACET_ADDRESS;
  const init = process.env.MULTISIG_INIT_ADDRESS;
  if (!facet || !init) throw new Error("Set MULTISIG_FACET_ADDRESS and MULTISIG_INIT_ADDRESS");

  console.log("Verifying MultisigFacet:", facet);
  try {
    await hre.run("verify:verify", { address: facet, constructorArguments: [] });
  } catch (e) { console.error("MultisigFacet verify:", e.message); }

  console.log("Verifying MultisigInit:", init);
  try {
    await hre.run("verify:verify", { address: init, constructorArguments: [] });
  } catch (e) { console.error("MultisigInit verify:", e.message); }
}

if (require.main === module) {
  main().then(() => process.exit(0)).catch((e) => { console.error(e); process.exit(1); });
}

module.exports = { main };


