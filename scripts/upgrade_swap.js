require("dotenv").config();
const { ethers } = require("hardhat");

function getSelectors(contract) {
  const selectors = [];
  for (const fragment of contract.interface.fragments) {
    if (fragment.type === 'function' && fragment.name !== 'init') {
      selectors.push(contract.interface.getFunction(fragment.name).selector);
    }
  }
  return selectors;
}

const FacetCutAction = { Add: 0, Replace: 1, Remove: 2 };

async function upgradeSwap() {
  const accounts = await ethers.getSigners();
  const deployer = accounts[0];
  const diamondAddress = process.env.DIAMOND_ADDRESS;
  if (!diamondAddress) throw new Error("Set DIAMOND_ADDRESS env var");

  console.log("Using deployer:", deployer.address);
  console.log("Diamond:", diamondAddress);

  // Deploy Swap facet and initializer
  const SwapFacet = await ethers.getContractFactory("SwapFacet");
  const swapFacet = await SwapFacet.deploy();
  await swapFacet.waitForDeployment();
  const swapFacetAddress = await swapFacet.getAddress();
  console.log("SwapFacet:", swapFacetAddress);

  const SwapInit = await ethers.getContractFactory("SwapInit");
  const swapInit = await SwapInit.deploy();
  await swapInit.waitForDeployment();
  const swapInitAddress = await swapInit.getAddress();
  console.log("SwapInit:", swapInitAddress);

  // Prepare cut
  const selectors = getSelectors(swapFacet);
  const cut = [
    { facetAddress: swapFacetAddress, action: FacetCutAction.Add, functionSelectors: selectors }
  ];

  // Prepare init call
  const iface = new ethers.Interface([
    "function init((uint256 exchangeRate,bool swapEnabled))"
  ]);
  const functionCall = iface.encodeFunctionData("init", [{ exchangeRate: ethers.parseUnits("1000", 0), swapEnabled: true }]);

  const diamondCut = await ethers.getContractAt("IDiamondCut", diamondAddress);
  const tx = await diamondCut.diamondCut(cut, swapInitAddress, functionCall);
  console.log("tx:", tx.hash);
  const receipt = await tx.wait();
  if (!receipt.status) throw Error(`Diamond upgrade failed: ${tx.hash}`);
  console.log("Swap facet added.");
}

if (require.main === module) {
  upgradeSwap().then(() => process.exit(0)).catch((e) => { console.error(e); process.exit(1); });
}

module.exports = { upgradeSwap };


