// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {LibMultisig} from "../facets/MultisigFacet.sol";

contract MultisigInit {
    struct Args {
        address[] owners;
        uint256 required;
    }

    function init(Args memory args) external {
        require(args.owners.length > 0, "MSInit: no owners");
        require(
            args.required > 0 && args.required <= args.owners.length,
            "MSInit: bad req"
        );

        LibMultisig.MultisigStorage storage ms = LibMultisig.multisigStorage();
        for (uint256 i = 0; i < args.owners.length; i++) {
            address owner = args.owners[i];
            require(owner != address(0), "MSInit: owner=0");
            require(!ms.isOwner[owner], "MSInit: dup owner");
            ms.isOwner[owner] = true;
            ms.owners.push(owner);
        }
        ms.required = args.required;
    }
}
