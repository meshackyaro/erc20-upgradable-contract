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

async function upgradeMultisig() {
  const accounts = await ethers.getSigners();
  const deployer = accounts[0];
  const diamondAddress = process.env.DIAMOND_ADDRESS;
  if (!diamondAddress) throw new Error("Set DIAMOND_ADDRESS env var");

  console.log("Using deployer:", deployer.address);
  console.log("Diamond:", diamondAddress);

  // Deploy facet and initializer
  const MultisigFacet = await ethers.getContractFactory("MultisigFacet");
  const multisigFacet = await MultisigFacet.deploy();
  await multisigFacet.waitForDeployment();
  const multisigAddress = await multisigFacet.getAddress();
  console.log("MultisigFacet:", multisigAddress);

  const MultisigInit = await ethers.getContractFactory("MultisigInit");
  const multisigInit = await MultisigInit.deploy();
  await multisigInit.waitForDeployment();
  const multisigInitAddress = await multisigInit.getAddress();
  console.log("MultisigInit:", multisigInitAddress);

  const selectors = getSelectors(multisigFacet);
  const cut = [
    { facetAddress: multisigAddress, action: FacetCutAction.Add, functionSelectors: selectors }
  ];

  // Prepare init call
  const iface = new ethers.Interface([
    "function init((address[] owners,uint256 required))"
  ]);
  const owners = process.env.MULTISIG_OWNERS ? process.env.MULTISIG_OWNERS.split(',') : [deployer.address];
  const required = process.env.MULTISIG_REQUIRED ? BigInt(process.env.MULTISIG_REQUIRED) : 1n;
  const functionCall = iface.encodeFunctionData("init", [{ owners, required }]);

  const diamondCut = await ethers.getContractAt("IDiamondCut", diamondAddress);
  const tx = await diamondCut.diamondCut(cut, multisigInitAddress, functionCall);
  console.log("tx:", tx.hash);
  const receipt = await tx.wait();
  if (!receipt.status) throw Error(`Diamond upgrade failed: ${tx.hash}`);
  console.log("Multisig facet added.");
}

if (require.main === module) {
  upgradeMultisig().then(() => process.exit(0)).catch((e) => { console.error(e); process.exit(1); });
}

module.exports = { upgradeMultisig };


