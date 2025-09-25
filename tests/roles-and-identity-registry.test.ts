import { describe, expect, it, beforeEach } from "vitest";

const accounts = simnet.getAccounts();
const deployer = accounts.get("deployer")!;
const wallet1 = accounts.get("wallet_1")!;
const wallet2 = accounts.get("wallet_2")!;

/*
  Test suite for the roles-and-identity-registry contract
  Tests core functionality and error conditions
*/

describe("Roles and Identity Registry Contract", () => {
  beforeEach(() => {
    simnet.setEpoch("3.0");
  });

  describe("Basic Tests", () => {
    it("should ensure simnet is initialized", () => {
      expect(simnet.blockHeight).toBeDefined();
    });

    it("should have the contract deployed", () => {
      const response = simnet.callReadOnlyFn(
        "roles-and-identity-registry",
        "get-next-org-id",
        [],
        deployer
      );

      expect(response.result).toBeUint(1);
    });

  });
});
