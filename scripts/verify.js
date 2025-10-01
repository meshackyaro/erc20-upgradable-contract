const hre = require("hardhat");

async function main() {
  const ownerAddress = "0x43bcA2D4f5398117c3516499609c6e11909d90E9";
  const diamondAddress = "0xE59774c9500ae259eF5f3B9a2FF47B3242D652e9";
  const diamondCutFacetAddress = "0x2537ED95d481521FDC06e107D9122a23a6AfA08f";
  const diamondInitAddress = "0x3b61bfE2731FeC4D8d0F2fDaC10B566498DE1868";
  const diamondLoupeFacetAddress = "0x9161A73e9440B1Bb1112ab897F97979467bE1924";
  const erc20Facet = "0xa33cA0CC25B3B13562e449990fD86f70575a6e77"

  console.log("Verifying DiamondCutFacet...");
  await hre.run("verify:verify", {
    address: diamondCutFacetAddress,
    constructorArguments: [],
  });

  console.log("Verifying Diamond...");
  await hre.run("verify:verify", {
    address: diamondAddress,
    constructorArguments: [ownerAddress, diamondCutFacetAddress],
  });

  console.log("Verifying DiamondInit...");
  await hre.run("verify:verify", {
    address: diamondInitAddress,
    constructorArguments: [],
  });

  // Add other facets addresses from your deployment logs
  console.log("Verifying DiamondLoupeFacet...");
  await hre.run("verify:verify", {
    address: diamondLoupeFacetAddress,
    constructorArguments: [],
  });

  console.log("Verifying ERC20Facet...");
  await hre.run("verify:verify", {
    address: erc20Facet,
    constructorArguments: [],
  });
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});