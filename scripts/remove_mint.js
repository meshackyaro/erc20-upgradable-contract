const { ethers } = require("hardhat");

const FacetCutAction = { Add: 0, Replace: 1, Remove: 2 };

async function removeMint() {
  const diamondAddress = process.env.DIAMOND_ADDRESS;
  if (!diamondAddress) throw new Error("Set DIAMOND_ADDRESS env var");

  const iface = new ethers.Interface([
    "function mint(address to,uint256 amount)"
  ]);
  const selector = iface.getFunction("mint").selector;

  const cut = [
    { facetAddress: ethers.ZeroAddress, action: FacetCutAction.Remove, functionSelectors: [selector] }
  ];

  const diamondCut = await ethers.getContractAt("IDiamondCut", diamondAddress);
  const tx = await diamondCut.diamondCut(cut, ethers.ZeroAddress, "0x");
  console.log("tx:", tx.hash);
  const receipt = await tx.wait();
  if (!receipt.status) throw Error(`Remove mint failed: ${tx.hash}`);
  console.log("mint(address,uint256) removed from diamond.");
}

if (require.main === module) {
  removeMint().then(() => process.exit(0)).catch((e) => { console.error(e); process.exit(1); });
}

module.exports = { removeMint };


