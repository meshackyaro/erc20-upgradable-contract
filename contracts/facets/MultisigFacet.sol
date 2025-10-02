// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

library LibMultisig {
    bytes32 internal constant MULTISIG_STORAGE_POSITION =
        keccak256("diamond.standard.multisig.storage");

    struct Transaction {
        address to;
        uint256 value;
        bytes data;
        bool executed;
        uint256 numConfirmations;
    }

    struct MultisigStorage {
        mapping(address => bool) isOwner;
        address[] owners;
        uint256 required;
        Transaction[] transactions;
        mapping(uint256 => mapping(address => bool)) isConfirmed;
    }

    function multisigStorage()
        internal
        pure
        returns (MultisigStorage storage ms)
    {
        bytes32 position = MULTISIG_STORAGE_POSITION;
        assembly {
            ms.slot := position
        }
    }
}

contract MultisigFacet {
    event OwnerAdded(address indexed owner);
    event OwnerRemoved(address indexed owner);
    event RequirementChanged(uint256 required);
    event SubmitTransaction(
        address indexed owner,
        uint256 indexed txIndex,
        address indexed to,
        uint256 value,
        bytes data
    );
    event ConfirmTransaction(address indexed owner, uint256 indexed txIndex);
    event RevokeConfirmation(address indexed owner, uint256 indexed txIndex);
    event ExecuteTransaction(address indexed owner, uint256 indexed txIndex);

    modifier onlyOwner() {
        require(
            LibMultisig.multisigStorage().isOwner[msg.sender],
            "MS: not owner"
        );
        _;
    }

    modifier txExists(uint256 txIndex) {
        require(
            txIndex < LibMultisig.multisigStorage().transactions.length,
            "MS: tx !exists"
        );
        _;
    }

    modifier notExecuted(uint256 txIndex) {
        require(
            !LibMultisig.multisigStorage().transactions[txIndex].executed,
            "MS: executed"
        );
        _;
    }

    modifier notConfirmed(uint256 txIndex) {
        require(
            !LibMultisig.multisigStorage().isConfirmed[txIndex][msg.sender],
            "MS: confirmed"
        );
        _;
    }

    function getOwners() external view returns (address[] memory) {
        return LibMultisig.multisigStorage().owners;
    }

    function getRequirement() external view returns (uint256) {
        return LibMultisig.multisigStorage().required;
    }

    function getTransaction(
        uint256 txIndex
    )
        external
        view
        returns (
            address to,
            uint256 value,
            bytes memory data,
            bool executed,
            uint256 numConfirmations
        )
    {
        LibMultisig.Transaction storage transaction = LibMultisig
            .multisigStorage()
            .transactions[txIndex];
        return (
            transaction.to,
            transaction.value,
            transaction.data,
            transaction.executed,
            transaction.numConfirmations
        );
    }

    function submitTransaction(
        address to,
        uint256 value,
        bytes memory data
    ) external onlyOwner {
        LibMultisig.MultisigStorage storage ms = LibMultisig.multisigStorage();
        uint256 txIndex = ms.transactions.length;
        ms.transactions.push(
            LibMultisig.Transaction({
                to: to,
                value: value,
                data: data,
                executed: false,
                numConfirmations: 0
            })
        );
        emit SubmitTransaction(msg.sender, txIndex, to, value, data);
    }

    function confirmTransaction(
        uint256 txIndex
    )
        external
        onlyOwner
        txExists(txIndex)
        notExecuted(txIndex)
        notConfirmed(txIndex)
    {
        LibMultisig.MultisigStorage storage ms = LibMultisig.multisigStorage();
        ms.isConfirmed[txIndex][msg.sender] = true;
        ms.transactions[txIndex].numConfirmations += 1;
        emit ConfirmTransaction(msg.sender, txIndex);
    }

    function revokeConfirmation(
        uint256 txIndex
    ) external onlyOwner txExists(txIndex) notExecuted(txIndex) {
        LibMultisig.MultisigStorage storage ms = LibMultisig.multisigStorage();
        require(ms.isConfirmed[txIndex][msg.sender], "MS: not confirmed");
        ms.isConfirmed[txIndex][msg.sender] = false;
        ms.transactions[txIndex].numConfirmations -= 1;
        emit RevokeConfirmation(msg.sender, txIndex);
    }

    function executeTransaction(
        uint256 txIndex
    ) external onlyOwner txExists(txIndex) notExecuted(txIndex) {
        LibMultisig.MultisigStorage storage ms = LibMultisig.multisigStorage();
        LibMultisig.Transaction storage transaction = ms.transactions[txIndex];
        require(
            transaction.numConfirmations >= ms.required,
            "MS: insufficient confs"
        );
        transaction.executed = true;

        (bool success, ) = transaction.to.call{value: transaction.value}(
            transaction.data
        );
        require(success, "MS: tx failed");
        emit ExecuteTransaction(msg.sender, txIndex);
    }

    // Admin: manage owners and requirement (should itself be gated by multisig usage in practice)
    function addOwner(address owner) external onlyOwner {
        LibMultisig.MultisigStorage storage ms = LibMultisig.multisigStorage();
        require(owner != address(0), "MS: owner=0");
        require(!ms.isOwner[owner], "MS: exists");
        ms.isOwner[owner] = true;
        ms.owners.push(owner);
        emit OwnerAdded(owner);
    }

    function removeOwner(address owner) external onlyOwner {
        LibMultisig.MultisigStorage storage ms = LibMultisig.multisigStorage();
        require(ms.isOwner[owner], "MS: !owner");
        ms.isOwner[owner] = false;
        // remove from array
        uint256 len = ms.owners.length;
        for (uint256 i = 0; i < len; i++) {
            if (ms.owners[i] == owner) {
                ms.owners[i] = ms.owners[len - 1];
                ms.owners.pop();
                break;
            }
        }
        if (ms.required > ms.owners.length) {
            ms.required = ms.owners.length;
            emit RequirementChanged(ms.required);
        }
        emit OwnerRemoved(owner);
    }

    function changeRequirement(uint256 _required) external onlyOwner {
        LibMultisig.MultisigStorage storage ms = LibMultisig.multisigStorage();
        require(_required > 0 && _required <= ms.owners.length, "MS: bad req");
        ms.required = _required;
        emit RequirementChanged(_required);
    }
}
